// ui.jsx — shared primitives: Phone shell, glass tab bar, cards, charts, controls

const { useState, useEffect, useRef } = React;

// ── Phone shell (custom, for full control) ─────────────────────
function Phone({ children, statusDark = false, statusTime = '9:41' }) {
  return (
    <div style={{
      width: 402, height: 874, borderRadius: 52, position: 'relative',
      overflow: 'hidden', background: '#000',
      boxShadow: '0 50px 100px rgba(8,16,12,0.34), 0 0 0 11px #0a0a0c, 0 0 0 12px #2a2a2e',
      fontFamily: SF, WebkitFontSmoothing: 'antialiased',
    }}>
      {/* dynamic island */}
      <div style={{
        position: 'absolute', top: 12, left: '50%', transform: 'translateX(-50%)',
        width: 126, height: 37, borderRadius: 24, background: '#000', zIndex: 200,
      }} />
      {/* status bar */}
      <div style={{ position: 'absolute', top: 0, left: 0, right: 0, zIndex: 150, pointerEvents: 'none' }}>
        <IOSStatusBar dark={statusDark} time={statusTime} />
      </div>
      {/* content */}
      <div style={{ position: 'absolute', inset: 0, overflow: 'hidden' }}>{children}</div>
      {/* home indicator */}
      <div style={{
        position: 'absolute', bottom: 0, left: 0, right: 0, zIndex: 190,
        height: 30, display: 'flex', justifyContent: 'center', alignItems: 'flex-end',
        paddingBottom: 8, pointerEvents: 'none',
      }}>
        <div style={{ width: 139, height: 5, borderRadius: 100, background: statusDark ? 'rgba(255,255,255,0.6)' : 'rgba(0,0,0,0.32)' }} />
      </div>
    </div>
  );
}

// scrollable screen body with top safe-area + bottom space for tab bar
function ScreenScroll({ children, t, pad = true, bottom = 116, top = 60, bg, grad }) {
  return (
    <div style={{
      position: 'absolute', inset: 0, overflowY: 'auto', overflowX: 'hidden',
      background: grad ? t.bgGrad : (bg || t.bg),
      WebkitOverflowScrolling: 'touch',
    }}>
      <div style={{ paddingTop: top, paddingBottom: bottom, paddingLeft: pad ? 18 : 0, paddingRight: pad ? 18 : 0 }}>
        {children}
      </div>
    </div>
  );
}

// ── Glass tab bar (5 tabs, center scan) ────────────────────────
function TabBar({ tab, onTab, onScan, t }) {
  const tabs = [
    { id: 'home', icon: 'house', label: 'Home' },
    { id: 'insights', icon: 'chart', label: 'Insights' },
    { id: 'scan', icon: 'scan', label: '' },
    { id: 'sage', icon: 'sparkles', label: 'Sage' },
    { id: 'list', icon: 'list', label: 'List' },
  ];
  return (
    <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, zIndex: 120, pointerEvents: 'none' }}>
      <div style={{ position: 'relative', padding: '0 14px 26px' }}>
        <div style={{
          ...glass(t), borderRadius: 30, height: 64, display: 'flex', alignItems: 'center',
          padding: '0 6px', pointerEvents: 'auto',
          boxShadow: t.mode === 'dark' ? '0 8px 30px rgba(0,0,0,0.55), inset 0 1px 0 rgba(255,255,255,0.12)' : '0 8px 30px rgba(16,24,32,0.16), inset 0 1px 0 rgba(255,255,255,0.9)',
        }}>
          {tabs.map(tb => {
            if (tb.id === 'scan') {
              return (
                <button key="scan" onClick={onScan} style={{
                  flex: 1, display: 'flex', justifyContent: 'center', alignItems: 'center',
                  background: 'none', border: 'none', cursor: 'pointer', padding: 0,
                }}>
                  <div style={{
                    width: 54, height: 54, borderRadius: 27, marginTop: -2,
                    background: `linear-gradient(160deg, ${t.accent}, ${t.accentDeep})`,
                    display: 'flex', alignItems: 'center', justifyContent: 'center',
                    boxShadow: `0 6px 18px ${t.accent}66, inset 0 1px 0 rgba(255,255,255,0.5)`,
                  }}>
                    <Icon name="scan-frame" size={26} color="#fff" stroke={2.3} />
                  </div>
                </button>
              );
            }
            const active = tab === tb.id;
            return (
              <button key={tb.id} onClick={() => onTab(tb.id)} style={{
                flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 3,
                background: 'none', border: 'none', cursor: 'pointer', padding: '8px 0',
              }}>
                <Icon name={tb.icon} size={24} color={active ? t.accent : t.tertiary} fill={active} stroke={active ? 2 : 1.9} />
                <span style={{ fontSize: 10, fontWeight: active ? 650 : 500, color: active ? t.accent : t.tertiary, letterSpacing: 0.1 }}>{tb.label}</span>
              </button>
            );
          })}
        </div>
      </div>
    </div>
  );
}

// ── Card ───────────────────────────────────────────────────────
function Card({ children, t, style = {}, pad = 16, onClick, elevated }) {
  return (
    <div onClick={onClick} style={{
      background: elevated ? t.cardElevated : t.card, borderRadius: 22, padding: pad,
      boxShadow: t.shadow, position: 'relative', cursor: onClick ? 'pointer' : 'default',
      ...style,
    }}>{children}</div>
  );
}

// ── Button ─────────────────────────────────────────────────────
function Button({ children, t, onClick, variant = 'primary', size = 'lg', icon, style = {}, full }) {
  const base = {
    display: 'inline-flex', alignItems: 'center', justifyContent: 'center', gap: 8,
    border: 'none', cursor: 'pointer', fontFamily: SF, fontWeight: 650,
    borderRadius: size === 'lg' ? 16 : 13,
    padding: size === 'lg' ? '15px 22px' : '9px 15px',
    fontSize: size === 'lg' ? 17 : 15, width: full ? '100%' : undefined,
    letterSpacing: -0.2, transition: 'transform .12s, filter .12s', WebkitTapHighlightColor: 'transparent',
    ...style,
  };
  const variants = {
    primary: { background: `linear-gradient(160deg, ${t.accent}, ${t.accentDeep})`, color: '#fff', boxShadow: `0 6px 16px ${t.accent}40` },
    soft:    { background: t.accentSoft, color: t.accentText },
    fill:    { background: t.fill, color: t.label },
    ghost:   { background: 'transparent', color: t.accent },
    dark:    { background: t.label, color: t.bg },
  };
  return (
    <button onClick={onClick}
      onMouseDown={e => e.currentTarget.style.transform = 'scale(0.97)'}
      onMouseUp={e => e.currentTarget.style.transform = 'scale(1)'}
      onMouseLeave={e => e.currentTarget.style.transform = 'scale(1)'}
      style={{ ...base, ...variants[variant] }}>
      {icon && <Icon name={icon} size={size === 'lg' ? 20 : 17} color="currentColor" stroke={2.2} />}
      {children}
    </button>
  );
}

// ── Store badge (monogram tile) ────────────────────────────────
function StoreBadge({ store, size = 38, radius = 11, t }) {
  const s = STORES[store];
  return (
    <div style={{
      width: size, height: size, borderRadius: radius, flexShrink: 0,
      background: `linear-gradient(155deg, ${s.color}, ${shade(s.color, -18)})`,
      display: 'flex', alignItems: 'center', justifyContent: 'center',
      color: '#fff', fontWeight: 750, fontSize: size * 0.36, letterSpacing: 0.3,
      boxShadow: 'inset 0 1px 0 rgba(255,255,255,0.3)',
    }}>{s.short}</div>
  );
}

function shade(hex, pct) {
  const n = parseInt(hex.slice(1), 16);
  let r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255;
  r = Math.max(0, Math.min(255, r + (r * pct / 100)));
  g = Math.max(0, Math.min(255, g + (g * pct / 100)));
  b = Math.max(0, Math.min(255, b + (b * pct / 100)));
  return '#' + ((1 << 24) + (Math.round(r) << 16) + (Math.round(g) << 8) + Math.round(b)).toString(16).slice(1);
}

// ── Progress ring ──────────────────────────────────────────────
function Ring({ progress, size = 120, stroke = 12, t, color, track, children }) {
  const r = (size - stroke) / 2;
  const c = 2 * Math.PI * r;
  const off = c * (1 - Math.max(0, Math.min(1, progress)));
  return (
    <div style={{ position: 'relative', width: size, height: size }}>
      <svg width={size} height={size} style={{ transform: 'rotate(-90deg)' }}>
        <circle cx={size/2} cy={size/2} r={r} fill="none" stroke={track || t.fill} strokeWidth={stroke} />
        <circle cx={size/2} cy={size/2} r={r} fill="none" stroke={color || t.accent} strokeWidth={stroke}
          strokeDasharray={c} strokeDashoffset={off} strokeLinecap="round"
          style={{ transition: 'stroke-dashoffset 1s cubic-bezier(.2,.8,.2,1)' }} />
      </svg>
      <div style={{ position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center' }}>
        {children}
      </div>
    </div>
  );
}

// ── Sparkline ──────────────────────────────────────────────────
function Sparkline({ data, w = 120, h = 38, color, fill, t, strokeW = 2.2 }) {
  const min = Math.min(...data), max = Math.max(...data);
  const range = max - min || 1;
  const pts = data.map((v, i) => [ (i / (data.length - 1)) * w, h - 4 - ((v - min) / range) * (h - 8) ]);
  const line = pts.map((p, i) => (i ? 'L' : 'M') + p[0].toFixed(1) + ' ' + p[1].toFixed(1)).join(' ');
  const area = line + ` L${w} ${h} L0 ${h} Z`;
  const col = color || t.accent;
  const gid = 'sg' + Math.random().toString(36).slice(2, 7);
  return (
    <svg width={w} height={h} style={{ display: 'block', overflow: 'visible' }}>
      {fill && <><defs><linearGradient id={gid} x1="0" y1="0" x2="0" y2="1"><stop offset="0" stopColor={col} stopOpacity="0.22" /><stop offset="1" stopColor={col} stopOpacity="0" /></linearGradient></defs>
        <path d={area} fill={`url(#${gid})`} /></>}
      <path d={line} fill="none" stroke={col} strokeWidth={strokeW} strokeLinecap="round" strokeLinejoin="round" />
      <circle cx={pts[pts.length-1][0]} cy={pts[pts.length-1][1]} r={3} fill={col} />
    </svg>
  );
}

// ── Segmented control ──────────────────────────────────────────
function Segmented({ options, value, onChange, t }) {
  return (
    <div style={{ display: 'flex', background: t.fill, borderRadius: 11, padding: 2, position: 'relative' }}>
      {options.map(o => {
        const active = o.id === value;
        return (
          <button key={o.id} onClick={() => onChange(o.id)} style={{
            flex: 1, border: 'none', cursor: 'pointer', borderRadius: 9, padding: '7px 4px',
            fontSize: 14, fontWeight: active ? 650 : 550, fontFamily: SF,
            color: active ? t.label : t.secondary,
            background: active ? t.card : 'transparent',
            boxShadow: active ? (t.mode === 'dark' ? '0 1px 4px rgba(0,0,0,0.5)' : '0 1px 4px rgba(16,24,32,0.12)') : 'none',
            transition: 'all .18s',
          }}>{o.label}</button>
        );
      })}
    </div>
  );
}

// ── Bottom sheet ───────────────────────────────────────────────
function Sheet({ open, onClose, children, t, height = 'auto', dark }) {
  const [show, setShow] = useState(open);
  useEffect(() => { if (open) setShow(true); }, [open]);
  if (!show && !open) return null;
  return (
    <div style={{ position: 'absolute', inset: 0, zIndex: 160, display: 'flex', flexDirection: 'column', justifyContent: 'flex-end',
      pointerEvents: open ? 'auto' : 'none' }}>
      <div onClick={onClose} style={{ position: 'absolute', inset: 0, background: 'rgba(0,0,0,0.42)', opacity: open ? 1 : 0, transition: 'opacity .3s' }} />
      <div onTransitionEnd={() => { if (!open) setShow(false); }} style={{
        position: 'relative', background: t.bg, borderRadius: '26px 26px 0 0', maxHeight: '92%',
        transform: open ? 'translateY(0)' : 'translateY(110%)', transition: 'transform .42s cubic-bezier(.2,.85,.25,1)',
        boxShadow: '0 -10px 40px rgba(0,0,0,0.25)', overflow: 'hidden', display: 'flex', flexDirection: 'column',
      }}>
        <div style={{ display: 'flex', justifyContent: 'center', paddingTop: 8 }}>
          <div style={{ width: 38, height: 5, borderRadius: 3, background: t.quaternary }} />
        </div>
        {children}
      </div>
    </div>
  );
}

// ── Section header row ─────────────────────────────────────────
function SectionHead({ title, action, onAction, t, style }) {
  return (
    <div style={{ display: 'flex', alignItems: 'baseline', justifyContent: 'space-between', margin: '0 4px 10px', ...style }}>
      <span style={{ fontSize: 20, fontWeight: 750, color: t.label, letterSpacing: -0.4 }}>{title}</span>
      {action && <span onClick={onAction} style={{ fontSize: 15, fontWeight: 600, color: t.accent, cursor: 'pointer' }}>{action}</span>}
    </div>
  );
}

Object.assign(window, { Phone, ScreenScroll, TabBar, Card, Button, StoreBadge, Ring, Sparkline, Segmented, Sheet, SectionHead, shade });
