// screen-scan.jsx — receipt capture → AI analysis → parsed result. Full-screen overlay.

function FauxReceipt({ t, blur = false, scale = 1, dark = true }) {
  const lines = RECEIPTS[0].lines;
  const ink = dark ? '#2a2a2a' : t.label;
  return (
    <div style={{
      width: 220 * scale, background: '#fbfbf7', borderRadius: 6, padding: 18 * scale,
      fontFamily: MONO, color: ink, boxShadow: '0 20px 50px rgba(0,0,0,0.4)',
      filter: blur ? 'blur(3.5px)' : 'none', transition: 'filter .4s',
      transform: blur ? 'rotate(-1.5deg)' : 'rotate(0deg)',
    }}>
      <div style={{ textAlign: 'center', marginBottom: 10 * scale }}>
        <div style={{ fontWeight: 800, fontSize: 14 * scale, letterSpacing: 1 }}>FRESHMART</div>
        <div style={{ fontSize: 8 * scale, opacity: 0.6 }}>210 Riverside Ave</div>
        <div style={{ fontSize: 8 * scale, opacity: 0.6 }}>Jun 14 2026  18:12</div>
      </div>
      <div style={{ borderTop: '1px dashed #bbb', borderBottom: '1px dashed #bbb', padding: `${8*scale}px 0`, display: 'flex', flexDirection: 'column', gap: 5 * scale }}>
        {lines.map((l, k) => (
          <div key={k} style={{ display: 'flex', justifyContent: 'space-between', fontSize: 9 * scale }}>
            <span>{l.name.slice(0, 14)}</span><span>{l.price.toFixed(2)}</span>
          </div>
        ))}
      </div>
      <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 11 * scale, fontWeight: 800, marginTop: 8 * scale }}>
        <span>TOTAL</span><span>$38.74</span>
      </div>
      <div style={{ textAlign: 'center', fontSize: 7 * scale, opacity: 0.5, marginTop: 8 * scale }}>★ THANK YOU ★</div>
    </div>
  );
}

function ScanFlow({ t, onClose, onSaved }) {
  const [stage, setStage] = useState('camera'); // camera | review | analyzing | result | saved
  const [shots, setShots] = useState([]);       // {id, blurry}
  const [flash, setFlash] = useState(false);
  const dark = stage === 'camera' || stage === 'analyzing';

  const capture = () => {
    setFlash(true);
    setTimeout(() => setFlash(false), 180);
    setShots(prev => [...prev, { id: prev.length + 1, blurry: prev.length === 1 }]); // 2nd shot blurry
  };
  const retake = (id) => setShots(prev => prev.map(s => s.id === id ? { ...s, blurry: false } : s));
  const anyBlur = shots.some(s => s.blurry);

  return (
    <div style={{ position: 'absolute', inset: 0, zIndex: 165, background: dark ? '#0a0a0c' : t.bg, overflow: 'hidden', fontFamily: SF }}>
      {/* status bar */}
      <div style={{ position: 'absolute', top: 0, left: 0, right: 0, zIndex: 30, pointerEvents: 'none' }}>
        <IOSStatusBar dark={dark || t.mode === 'dark'} />
      </div>

      {stage === 'camera' && <CameraStage t={t} shots={shots} flash={flash} onCapture={capture} onClose={onClose} onReview={() => setStage('review')} />}
      {stage === 'review' && <ReviewStage t={t} shots={shots} anyBlur={anyBlur} onRetake={retake} onBack={() => setStage('camera')} onAnalyze={() => setStage('analyzing')} onClose={onClose} />}
      {stage === 'analyzing' && <AnalyzingStage t={t} count={shots.length} onDone={() => setStage('result')} />}
      {stage === 'result' && <ResultStage t={t} onClose={onClose} onSave={() => setStage('saved')} />}
      {stage === 'saved' && <SavedStage t={t} onClose={onSaved} />}
    </div>
  );
}

// ── Camera viewfinder ──────────────────────────────────────────
function CameraStage({ t, shots, flash, onCapture, onClose, onReview }) {
  return (
    <div style={{ position: 'absolute', inset: 0, background: 'radial-gradient(120% 80% at 50% 30%, #1a1a1f, #050506)' }}>
      {flash && <div style={{ position: 'absolute', inset: 0, background: '#fff', zIndex: 40, opacity: 0.9 }} />}
      {/* top bar */}
      <div style={{ position: 'absolute', top: 58, left: 0, right: 0, zIndex: 20, display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '0 18px' }}>
        <button onClick={onClose} style={{ width: 38, height: 38, borderRadius: 19, border: 'none', background: 'rgba(255,255,255,0.16)', backdropFilter: 'blur(10px)', display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer' }}>
          <Icon name="x" size={20} color="#fff" />
        </button>
        <div style={{ background: 'rgba(0,0,0,0.4)', backdropFilter: 'blur(10px)', borderRadius: 20, padding: '7px 14px', color: '#fff', fontSize: 13, fontWeight: 600, display: 'flex', alignItems: 'center', gap: 6 }}>
          <Icon name="sparkles" size={15} color={t.up} /> Scan receipt
        </div>
        <button style={{ width: 38, height: 38, borderRadius: 19, border: 'none', background: 'rgba(255,255,255,0.16)', backdropFilter: 'blur(10px)', display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer' }}>
          <Icon name="flash" size={19} color="#fff" />
        </button>
      </div>

      {/* viewfinder receipt */}
      <div style={{ position: 'absolute', inset: 0, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
        <div style={{ position: 'relative' }}>
          <FauxReceipt t={t} scale={1.15} />
          {/* scan frame corners */}
          <ScanCorners />
        </div>
      </div>

      {/* hint */}
      <div style={{ position: 'absolute', bottom: 196, left: 0, right: 0, textAlign: 'center', color: 'rgba(255,255,255,0.85)', fontSize: 13.5, fontWeight: 500 }}>
        {shots.length === 0 ? 'Fit the receipt inside the frame' : `${shots.length} photo${shots.length>1?'s':''} added · long receipt? snap each section`}
      </div>

      {/* thumbnails */}
      {shots.length > 0 && (
        <div style={{ position: 'absolute', bottom: 150, left: 18, display: 'flex', gap: 8 }}>
          {shots.map(s => (
            <div key={s.id} style={{ width: 40, height: 52, borderRadius: 7, background: '#fff', border: s.blurry ? `2px solid ${t.warn}` : '2px solid rgba(255,255,255,0.8)', position: 'relative', overflow: 'hidden', filter: s.blurry ? 'blur(1.2px)' : 'none' }}>
              <div style={{ position: 'absolute', inset: 0, padding: 4, fontFamily: MONO, fontSize: 4, color: '#333' }}>FRESHMART<br/>------<br/>item 2.39<br/>item 7.18<br/>item 5.49</div>
              {s.blurry && <div style={{ position: 'absolute', right: 2, bottom: 2, width: 12, height: 12, borderRadius: 6, background: t.warn, display: 'flex', alignItems: 'center', justifyContent: 'center' }}><Icon name="warning" size={8} color="#fff" stroke={2.5} /></div>}
            </div>
          ))}
        </div>
      )}

      {/* controls */}
      <div style={{ position: 'absolute', bottom: 54, left: 0, right: 0, display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '0 36px' }}>
        <button style={{ width: 46, height: 46, borderRadius: 11, border: 'none', background: 'rgba(255,255,255,0.16)', display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer' }}>
          <Icon name="photo-stack" size={22} color="#fff" />
        </button>
        <button onClick={onCapture} style={{ width: 76, height: 76, borderRadius: 38, border: '4px solid rgba(255,255,255,0.9)', background: 'transparent', cursor: 'pointer', display: 'flex', alignItems: 'center', justifyContent: 'center', padding: 0 }}>
          <div style={{ width: 60, height: 60, borderRadius: 30, background: '#fff' }} />
        </button>
        {shots.length > 0 ? (
          <button onClick={onReview} style={{ minWidth: 46, height: 46, padding: '0 16px', borderRadius: 23, border: 'none', background: t.accent, color: '#fff', fontWeight: 700, fontSize: 15, cursor: 'pointer', display: 'flex', alignItems: 'center', gap: 5 }}>
            Next <Icon name="chevron-right" size={16} color="#fff" stroke={2.5} />
          </button>
        ) : <div style={{ width: 46 }} />}
      </div>
    </div>
  );
}

function ScanCorners() {
  const C = ({ style }) => <div style={{ position: 'absolute', width: 30, height: 30, borderColor: '#fff', ...style }} />;
  const b = '3px solid';
  return (
    <div style={{ position: 'absolute', inset: -22, pointerEvents: 'none' }}>
      <C style={{ top: 0, left: 0, borderTop: b, borderLeft: b, borderTopLeftRadius: 10 }} />
      <C style={{ top: 0, right: 0, borderTop: b, borderRight: b, borderTopRightRadius: 10 }} />
      <C style={{ bottom: 0, left: 0, borderBottom: b, borderLeft: b, borderBottomLeftRadius: 10 }} />
      <C style={{ bottom: 0, right: 0, borderBottom: b, borderRight: b, borderBottomRightRadius: 10 }} />
    </div>
  );
}

// ── Review captured shots (blur prompt) ────────────────────────
function ReviewStage({ t, shots, anyBlur, onRetake, onBack, onAnalyze, onClose }) {
  return (
    <div style={{ position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column' }}>
      <FlowHeader t={t} title="Review photos" onBack={onBack} onClose={onClose} />
      <div style={{ flex: 1, overflowY: 'auto', padding: '4px 18px 20px' }}>
        <p style={{ fontSize: 14.5, color: t.secondary, lineHeight: 1.45, margin: '0 4px 16px' }}>We do a quick quality check before reading. {anyBlur ? <b style={{ color: t.warn }}>One photo looks too blurry.</b> : 'All photos look sharp.'}</p>
        <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
          {shots.map(s => (
            <Card key={s.id} t={t} pad={12} style={{ display: 'flex', alignItems: 'center', gap: 14, border: s.blurry ? `1.5px solid ${t.warn}55` : 'none' }}>
              <div style={{ width: 56, height: 72, borderRadius: 8, overflow: 'hidden', background: '#fbfbf7', flexShrink: 0, filter: s.blurry ? 'blur(2px)' : 'none', position: 'relative' }}>
                <div style={{ padding: 6, fontFamily: MONO, fontSize: 5, color: '#333' }}>FRESHMART<br/>--------<br/>Bananas 2.39<br/>Oat Milk 7.18<br/>Eggs 5.49<br/>Bread 4.25</div>
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 15, fontWeight: 700, color: t.label }}>Photo {s.id}{s.id === 1 ? ' · top' : ' · bottom'}</div>
                {s.blurry ? (
                  <div style={{ display: 'inline-flex', alignItems: 'center', gap: 5, marginTop: 4, color: t.warn, fontSize: 13, fontWeight: 600 }}>
                    <Icon name="warning" size={14} color={t.warn} /> Too blurry — text unreadable
                  </div>
                ) : (
                  <div style={{ display: 'inline-flex', alignItems: 'center', gap: 5, marginTop: 4, color: t.accent, fontSize: 13, fontWeight: 600 }}>
                    <Icon name="check-circle" size={14} color={t.accent} fill /> Sharp & readable
                  </div>
                )}
              </div>
              {s.blurry && <Button t={t} size="sm" variant="soft" onClick={() => onRetake(s.id)} icon="camera">Retake</Button>}
            </Card>
          ))}
        </div>
      </div>
      <div style={{ padding: '12px 18px 40px', background: t.bg, boxShadow: t.mode==='dark' ? 'none' : '0 -1px 0 ' + t.separator }}>
        <Button t={t} full onClick={onAnalyze} icon={anyBlur ? 'warning' : 'sparkles'} variant={anyBlur ? 'fill' : 'primary'}>
          {anyBlur ? 'Analyze anyway' : 'Analyze receipt'}
        </Button>
        {anyBlur && <div style={{ textAlign: 'center', fontSize: 12.5, color: t.secondary, marginTop: 10 }}>Retake the blurry photo for best accuracy</div>}
      </div>
    </div>
  );
}

// ── Analyzing (AI progress) ────────────────────────────────────
function AnalyzingStage({ t, count, onDone }) {
  const steps = ['Enhancing & de-skewing images', `Reading text from ${count} photo${count>1?'s':''}`, 'Matching products to catalog', 'Comparing prices across stores'];
  const [step, setStep] = useState(0);
  useEffect(() => {
    const timers = steps.map((_, i) => setTimeout(() => setStep(i + 1), 650 * (i + 1)));
    const fin = setTimeout(onDone, 650 * steps.length + 500);
    return () => { timers.forEach(clearTimeout); clearTimeout(fin); };
  }, []);
  return (
    <div style={{ position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', padding: 36, background: 'radial-gradient(120% 70% at 50% 35%, #11231a, #050506)' }}>
      {/* pulsing AI orb */}
      <div style={{ position: 'relative', width: 120, height: 120, marginBottom: 40 }}>
        <div style={{ position: 'absolute', inset: 0, borderRadius: 60, background: `radial-gradient(circle, ${t.up}, ${t.accentDeep})`, animation: 'gsPulse 1.6s ease-in-out infinite', boxShadow: `0 0 60px ${t.up}88` }} />
        <div style={{ position: 'absolute', inset: 0, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
          <Icon name="sparkles" size={48} color="#fff" />
        </div>
      </div>
      <div style={{ color: '#fff', fontSize: 22, fontWeight: 750, marginBottom: 28 }}>Reading your receipt…</div>
      <div style={{ width: '100%', maxWidth: 300, display: 'flex', flexDirection: 'column', gap: 14 }}>
        {steps.map((s, i) => {
          const done = step > i, active = step === i;
          return (
            <div key={i} style={{ display: 'flex', alignItems: 'center', gap: 12, opacity: done || active ? 1 : 0.4, transition: 'opacity .3s' }}>
              <div style={{ width: 24, height: 24, borderRadius: 12, background: done ? t.up : 'rgba(255,255,255,0.12)', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
                {done ? <Icon name="check" size={14} color="#fff" stroke={3} /> : active ? <div style={{ width: 9, height: 9, borderRadius: 5, background: t.up, animation: 'gsBlink 0.8s infinite' }} /> : null}
              </div>
              <span style={{ color: '#fff', fontSize: 15, fontWeight: active ? 650 : 500 }}>{s}</span>
            </div>
          );
        })}
      </div>
    </div>
  );
}

Object.assign(window, { ScanFlow, FauxReceipt });
