import SwiftUI
import SwiftData
import PhotosUI
import UIKit

/// Full-screen receipt scan flow: camera → review → analyzing → result → saved.
/// Mirrors `ScanFlow` in `screen-scan.jsx`, driven by a real camera + pipeline.
struct ScanFlowView: View {
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppState.self) private var appState
    @Environment(AppEnvironment.self) private var env
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query private var profiles: [UserProfile]
    @State private var model = ScanFlowModel()

    private var theme: AppTheme { themeManager.theme }

    var body: some View {
        ZStack {
            switch model.stage {
            case .camera:
                CameraStageView(model: model, theme: theme, onClose: close, onNext: { Task { await model.goToReview() } })
            case .review:
                ReviewStageView(model: model, theme: theme,
                                onBack: { model.stage = .camera; Task { await model.startCamera() } },
                                onClose: close,
                                onAnalyze: { Task { await model.analyze(location: env.location.currentLocation, context: modelContext) } })
            case .analyzing:
                AnalyzingStageView(model: model, theme: theme)
            case .result:
                ScanResultView(model: model, theme: theme, onClose: close,
                               onSave: { model.save(context: modelContext, profile: profiles.first) })
            case .saved:
                ScanSavedView(theme: theme, receipt: model.receipt,
                              onSeeOptions: { close(); appState.switchTo(.insights) },
                              onDone: close)
            }
        }
        .task {
            model.attach(env.makeScanCoordinator(cloudAIAllowed: profiles.first?.canUseCloudAI ?? false))
            await model.startCamera()
        }
    }

    private func close() {
        model.stopCamera()
        dismiss()
    }
}

// MARK: - Camera stage

private struct CameraStageView: View {
    @Bindable var model: ScanFlowModel
    let theme: AppTheme
    let onClose: () -> Void
    let onNext: () -> Void

    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        ZStack {
            if model.cameraUnavailable {
                RadialGradient(colors: [Color(hex: "1A1A1F"), Color(hex: "050506")], center: .init(x: 0.5, y: 0.3), startRadius: 5, endRadius: 500)
                    .ignoresSafeArea()
                VStack(spacing: 12) {
                    GSIcon(name: .camera, size: 40).foregroundStyle(.white.opacity(0.7))
                    Text("Camera unavailable").font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                    Text("Import a receipt photo from your library to continue.")
                        .font(.system(size: 13)).foregroundStyle(.white.opacity(0.7)).multilineTextAlignment(.center)
                }
                .padding(40)
            } else {
                CameraPreviewView(session: model.camera.session).ignoresSafeArea()
                Color.black.opacity(0.12).ignoresSafeArea()
            }

            if model.isFlashing { Color.white.opacity(0.9).ignoresSafeArea() }

            VStack {
                topBar
                Spacer()
                if !model.cameraUnavailable { ScanFrame().frame(width: 250, height: 320) }
                Spacer()
                hint
                thumbnails
                controls
            }
        }
        .onChange(of: pickerItem) { _, item in importPhoto(item) }
        .preferredColorScheme(.dark)
    }

    private var topBar: some View {
        HStack {
            circleButton(.close, action: onClose)
            Spacer()
            HStack(spacing: 6) {
                GSIcon(name: .sparkles, size: 15).foregroundStyle(theme.up)
                Text("Scan receipt").font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
            }
            .padding(.horizontal, 14).padding(.vertical, 7)
            .background(.black.opacity(0.4), in: Capsule())
            Spacer()
            circleButton(model.camera.isTorchOn ? .bolt : .flash, filled: model.camera.isTorchOn) {
                model.camera.isTorchOn.toggle()
            }
        }
        .padding(.horizontal, 18).padding(.top, 8)
    }

    private var hint: some View {
        Text(model.photos.isEmpty ? "Fit the receipt inside the frame" : "\(model.photos.count) photo\(model.photos.count > 1 ? "s" : "") added · long receipt? snap each section")
            .font(.system(size: 13.5, weight: .medium)).foregroundStyle(.white.opacity(0.85))
            .padding(.bottom, 14)
    }

    @ViewBuilder
    private var thumbnails: some View {
        if !model.photos.isEmpty {
            HStack(spacing: 8) {
                ForEach(model.photos) { photo in
                    Image(decorative: photo.cgImage, scale: 1)
                        .resizable().scaledToFill()
                        .frame(width: 40, height: 52).clipShape(RoundedRectangle(cornerRadius: 7))
                        .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(model.blurryPhotoIDs.contains(photo.id) ? theme.warn : .white.opacity(0.8), lineWidth: 2))
                }
                Spacer()
            }
            .padding(.horizontal, 18).padding(.bottom, 10)
        }
    }

    private var controls: some View {
        HStack {
            PhotosPicker(selection: $pickerItem, matching: .images) {
                GSIcon(name: .photoStack, size: 22).foregroundStyle(.white)
                    .frame(width: 46, height: 46).background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 11))
            }
            Spacer()
            Button { Task { await model.capture() } } label: {
                ZStack {
                    Circle().strokeBorder(.white.opacity(0.9), lineWidth: 4).frame(width: 76, height: 76)
                    Circle().fill(.white).frame(width: 60, height: 60)
                }
            }
            .buttonStyle(.plain)
            .disabled(model.cameraUnavailable || model.isCapturing)
            .opacity(model.cameraUnavailable ? 0.4 : 1)
            Spacer()
            if !model.photos.isEmpty {
                Button(action: onNext) {
                    HStack(spacing: 5) {
                        Text("Next").font(.system(size: 15, weight: .bold))
                        GSIcon(name: .chevronRight, size: 16, weight: .bold)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16).frame(height: 46)
                    .background(theme.accent, in: Capsule())
                }
                .buttonStyle(.plain)
            } else {
                Color.clear.frame(width: 46, height: 46)
            }
        }
        .padding(.horizontal, 36).padding(.bottom, 40)
    }

    private func circleButton(_ icon: GSIcon.Name, filled: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            GSIcon(name: icon, filled: filled, size: 19).foregroundStyle(.white)
                .frame(width: 38, height: 38).background(.white.opacity(0.16), in: Circle())
        }
        .buttonStyle(.plain)
    }

    private func importPhoto(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data)?.cgImage else { return }
            model.add(CapturedPhoto(cgImage: image, data: data))
        }
    }
}

/// White rounded scan-frame corners.
private struct ScanFrame: View {
    var body: some View {
        GeometryReader { geo in
            let len: CGFloat = 30
            ZStack {
                corner(at: .topLeading, in: geo.size, length: len)
                corner(at: .topTrailing, in: geo.size, length: len)
                corner(at: .bottomLeading, in: geo.size, length: len)
                corner(at: .bottomTrailing, in: geo.size, length: len)
            }
        }
    }

    private func corner(at alignment: Alignment, in size: CGSize, length: CGFloat) -> some View {
        let isTop = alignment == .topLeading || alignment == .topTrailing
        let isLeading = alignment == .topLeading || alignment == .bottomLeading
        return Path { path in
            let x = isLeading ? 0 : size.width
            let y = isTop ? 0 : size.height
            let dx: CGFloat = isLeading ? length : -length
            let dy: CGFloat = isTop ? length : -length
            path.move(to: CGPoint(x: x + dx, y: y))
            path.addLine(to: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x, y: y + dy))
        }
        .stroke(Color.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
    }
}

// MARK: - Review stage

private struct ReviewStageView: View {
    @Bindable var model: ScanFlowModel
    let theme: AppTheme
    let onBack: () -> Void
    let onClose: () -> Void
    let onAnalyze: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            FlowHeader(theme: theme, title: "Review photos", backTitle: "Camera", onBack: onBack, onClose: onClose)
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    (Text("We do a quick quality check before reading. ")
                     + (model.anyBlurry ? Text("One photo looks too blurry.").foregroundColor(theme.warn).bold() : Text("All photos look sharp.")))
                        .font(.system(size: 14.5)).foregroundStyle(theme.secondary)
                        .padding(.horizontal, 4).padding(.bottom, 4)

                    ForEach(Array(model.photos.enumerated()), id: \.element.id) { index, photo in
                        photoRow(index: index, photo: photo)
                    }
                }
                .padding(.horizontal, 18).padding(.vertical, 4)
            }
            bottomBar
        }
        .background(theme.bg.ignoresSafeArea())
    }

    private func photoRow(index: Int, photo: CapturedPhoto) -> some View {
        let blurry = model.blurryPhotoIDs.contains(photo.id)
        return GSCard(theme: theme, padding: 12) {
            HStack(spacing: 14) {
                Image(decorative: photo.cgImage, scale: 1)
                    .resizable().scaledToFill()
                    .frame(width: 56, height: 72).clipShape(RoundedRectangle(cornerRadius: 8))
                    .blur(radius: blurry ? 2 : 0)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Photo \(index + 1)").font(.system(size: 15, weight: .bold)).foregroundStyle(theme.label)
                    HStack(spacing: 5) {
                        GSIcon(name: blurry ? .warning : .checkCircle, filled: !blurry, size: 14)
                            .foregroundStyle(blurry ? theme.warn : theme.accent)
                        Text(blurry ? "Too blurry — text unreadable" : "Sharp & readable")
                            .font(.system(size: 13, weight: .semibold)).foregroundStyle(blurry ? theme.warn : theme.accent)
                    }
                }
                Spacer(minLength: 0)
                if blurry {
                    GSButton(title: "Retake", icon: .camera, variant: .soft, size: .sm, theme: theme) {
                        model.removePhoto(photo.id)
                        onBack()
                    }
                }
            }
        }
        .overlay(blurry ? RoundedRectangle(cornerRadius: 22).strokeBorder(theme.warn.opacity(0.33), lineWidth: 1.5) : nil)
    }

    private var bottomBar: some View {
        VStack(spacing: 10) {
            GSButton(title: model.anyBlurry ? "Analyze anyway" : "Analyze receipt",
                     icon: model.anyBlurry ? .warning : .sparkles,
                     variant: model.anyBlurry ? .fill : .primary, fullWidth: true, theme: theme, action: onAnalyze)
            if let error = model.errorMessage {
                Text(error).font(.system(size: 12.5)).foregroundStyle(theme.warn).multilineTextAlignment(.center)
            } else if model.anyBlurry {
                Text("Retake the blurry photo for best accuracy").font(.system(size: 12.5)).foregroundStyle(theme.secondary)
            }
        }
        .padding(.horizontal, 18).padding(.top, 12).padding(.bottom, 40)
        .background(theme.bg)
    }
}

// MARK: - Analyzing stage

private struct AnalyzingStageView: View {
    let model: ScanFlowModel
    let theme: AppTheme

    @State private var pulse = false
    private let steps = ["Enhancing & de-skewing images", "Reading text from photos", "Matching products to catalog", "Comparing prices across stores"]

    var body: some View {
        ZStack {
            RadialGradient(colors: [Color(hex: "11231A"), Color(hex: "050506")], center: .init(x: 0.5, y: 0.35), startRadius: 5, endRadius: 520)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                Circle()
                    .fill(RadialGradient(colors: [theme.up, theme.accentDeep], center: .center, startRadius: 2, endRadius: 70))
                    .frame(width: 120, height: 120)
                    .overlay(GSIcon(name: .sparkles, size: 48).foregroundStyle(.white))
                    .shadow(color: theme.up.opacity(0.53), radius: 40)
                    .scaleEffect(pulse ? 1.06 : 0.94)
                    .animation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true), value: pulse)
                    .padding(.bottom, 40)

                Text("Reading your receipt…").font(.system(size: 22, weight: .bold)).foregroundStyle(.white).padding(.bottom, 28)

                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                        stepRow(index: index, text: step)
                    }
                }
                .frame(maxWidth: 300)
            }
            .padding(36)
        }
        .onAppear { pulse = true }
        .preferredColorScheme(.dark)
    }

    private func stepRow(index: Int, text: String) -> some View {
        let current = model.analyzeStepIndex
        let done = current > index
        let active = current == index
        return HStack(spacing: 12) {
            ZStack {
                Circle().fill(done ? theme.up : .white.opacity(0.12)).frame(width: 24, height: 24)
                if done { GSIcon(name: .check, size: 14, weight: .heavy).foregroundStyle(.white) }
                else if active { Circle().fill(theme.up).frame(width: 9, height: 9) }
            }
            Text(text).font(.system(size: 15, weight: active ? .semibold : .regular)).foregroundStyle(.white)
            Spacer(minLength: 0)
        }
        .opacity(done || active ? 1 : 0.4)
        .animation(.easeOut(duration: 0.3), value: current)
    }
}
