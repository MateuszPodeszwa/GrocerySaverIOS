// screen-onboarding.jsx — first-run intro + freemium framing

function AppMark({ size = 84, radius = 20, t }) {
  return (
    <div style={{
      width: size, height: size, borderRadius: radius, position: 'relative',
      background: `linear-gradient(155deg, ${'#2BD16E'}, ${'#0C7C41'})`,
      display: 'flex', alignItems: 'center', justifyContent: 'center',
      boxShadow: '0 12px 30px rgba(12,124,65,0.4), inset 0 1.5px 0 rgba(255,255,255,0.4)',
    }}>
      <Icon name="leaf" size={size * 0.5} color="#fff" stroke={2} />
      <div style={{
        position: 'absolute', right: size * 0.16, bottom: size * 0.16,
        width: size * 0.3, height: size * 0.3, borderRadius: '50%',
        background: '#fff', display: 'flex', alignItems: 'center', justifyContent: 'center',
        boxShadow: '0 2px 6px rgba(0,0,0,0.18)', fontWeight: 800, color: '#0C7C41', fontSize: size * 0.2,
      }}>$</div>
    </div>
  );
}

function Onboarding({ t, onDone }) {
  const [i, setI] = useState(0);
  const slides = [
    { key: 'welcome' },
    { feature: true, icon: 'camera', title: 'Snap any receipt', body: 'Photograph your receipt and Grocery Saver reads every item, price, tax and store — automatically. Big receipt? Add several photos at once.' },
    { feature: true, icon: 'trend-down', title: 'See where it\u2019s cheaper', body: 'The more you scan, the smarter it gets. We track what you buy across stores and show you exactly where to get it for less.' },
    { feature: true, icon: 'sparkles', title: 'Ask Sage anything', body: '\u201CI want to cook minestrone.\u201D Sage builds your shopping list and routes each item to the store that sells it cheapest.' },
  ];
  const last = i === slides.length - 1;
  const s = slides[i];

  return (
    <div style={{ position: 'absolute', inset: 0, background: i === 0 ? 'linear-gradient(170deg,#0C7C41,#063b20)' : t.bg, transition: 'background .4s', overflow: 'hidden' }}>
      {/* skip */}
      {i > 0 && !last && (
        <button onClick={onDone} style={{ position: 'absolute', top: 60, right: 20, zIndex: 5, background: 'none', border: 'none', color: t.secondary, fontSize: 16, fontWeight: 600, cursor: 'pointer' }}>Skip</button>
      )}

      {i === 0 ? (
        <div style={{ position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', padding: 32, textAlign: 'center' }}>
          <AppMark size={96} radius={24} />
          <div style={{ color: '#fff', fontSize: 40, fontWeight: 800, letterSpacing: -0.8, marginTop: 30 }}>Grocery Saver</div>
          <div style={{ color: 'rgba(255,255,255,0.82)', fontSize: 18, fontWeight: 500, marginTop: 12, lineHeight: 1.45, maxWidth: 300 }}>Snap receipts. Spot savings.<br/>Spend less every week.</div>
          <div style={{ flex: 0 }} />
        </div>
      ) : (
        <div style={{ position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column', justifyContent: 'center', padding: '0 30px 200px' }}>
          <FeatureVisual which={i} t={t} />
          <div style={{ width: 58, height: 58, borderRadius: 16, background: t.accentSoft, display: 'flex', alignItems: 'center', justifyContent: 'center', marginBottom: 20 }}>
            <Icon name={s.icon} size={28} color={t.accent} stroke={2.1} />
          </div>
          <div style={{ fontSize: 30, fontWeight: 800, color: t.label, letterSpacing: -0.6, lineHeight: 1.1 }}>{s.title}</div>
          <div style={{ fontSize: 17, color: t.secondary, lineHeight: 1.5, marginTop: 14, maxWidth: 330 }}>{s.body}</div>
        </div>
      )}

      {/* bottom controls */}
      <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, padding: '0 28px 44px', display: 'flex', flexDirection: 'column', gap: 18 }}>
        <div style={{ display: 'flex', gap: 7, justifyContent: 'center' }}>
          {slides.map((_, k) => (
            <div key={k} style={{ width: k === i ? 22 : 7, height: 7, borderRadius: 4, background: k === i ? (i === 0 ? '#fff' : t.accent) : (i === 0 ? 'rgba(255,255,255,0.35)' : t.quaternary), transition: 'all .3s' }} />
          ))}
        </div>
        {i === 0 ? (
          <>
            <button onClick={() => setI(1)} style={{ background: '#fff', color: '#0C7C41', border: 'none', borderRadius: 16, padding: '16px', fontSize: 17, fontWeight: 700, cursor: 'pointer', fontFamily: SF }}>Get Started</button>
            <button onClick={onDone} style={{ background: 'none', border: 'none', color: 'rgba(255,255,255,0.85)', fontSize: 16, fontWeight: 600, cursor: 'pointer' }}>I already have an account</button>
          </>
        ) : last ? (
          <Button t={t} full onClick={onDone} icon="check">Allow Camera & Start</Button>
        ) : (
          <Button t={t} full onClick={() => setI(i + 1)}>Continue</Button>
        )}
        {last && <div style={{ textAlign: 'center', fontSize: 12.5, color: t.tertiary, marginTop: -6 }}>Free plan includes 5 scans / month · upgrade anytime</div>}
      </div>
    </div>
  );
}

// little real-UI fragment as the feature "illustration"
function FeatureVisual({ which, t }) {
  const box = { position: 'relative', height: 230, marginBottom: 30, display: 'flex', alignItems: 'center', justifyContent: 'center' };
  if (which === 1) {
    return (
      <div style={box}>
        <div style={{ width: 150, height: 200, borderRadius: 14, background: t.card, boxShadow: t.shadow, transform: 'rotate(-7deg)', padding: 14, fontFamily: MONO, fontSize: 9, color: t.secondary, position: 'relative' }}>
          <div style={{ fontWeight: 700, color: t.label, fontSize: 11 }}>FRESHMART</div>
          <div style={{ height: 1, background: t.separator, margin: '8px 0' }} />
          {['Bananas 2.39','Oat Milk 7.18','Eggs 5.49','Bread 4.25','Basil 2.49'].map((l,k)=>(<div key={k} style={{ display:'flex', justifyContent:'space-between', marginBottom: 6 }}><span>{l.split(' ').slice(0,-1).join(' ')}</span><span>{l.split(' ').slice(-1)}</span></div>))}
          {/* scan beam */}
          <div style={{ position:'absolute', left: 0, right: 0, top: 90, height: 28, background: `linear-gradient(180deg, ${t.accent}00, ${t.accent}55)`, borderTop: `2px solid ${t.accent}`, borderRadius: 4 }} />
        </div>
        <div style={{ position: 'absolute', right: 60, bottom: 18, transform: 'rotate(5deg)' }}>
          <div style={{ ...glass(t), borderRadius: 12, padding: '8px 12px', display: 'flex', alignItems: 'center', gap: 7, boxShadow: t.shadow }}>
            <Icon name="check-circle" size={18} color={t.accent} fill />
            <span style={{ fontSize: 12, fontWeight: 700, color: t.label }}>9 items read</span>
          </div>
        </div>
      </div>
    );
  }
  if (which === 2) {
    return (
      <div style={box}>
        <div style={{ width: 270, background: t.card, borderRadius: 18, boxShadow: t.shadow, padding: 16 }}>
          <div style={{ fontSize: 13, fontWeight: 700, color: t.label, marginBottom: 12 }}>Oat Milk · per litre</div>
          {[['green',2.79,true],['valu',2.99,false],['fresh',3.59,false]].map(([st,pr,best],k)=>(
            <div key={k} style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: 10 }}>
              <StoreBadge store={st} size={26} radius={8} t={t} />
              <div style={{ flex: 1, height: 8, borderRadius: 4, background: t.fill, overflow: 'hidden' }}>
                <div style={{ width: `${(pr/4)*100}%`, height: '100%', borderRadius: 4, background: best ? t.accent : t.quaternary }} />
              </div>
              <span style={{ fontFamily: MONO, fontSize: 12, fontWeight: 700, color: best ? t.accent : t.secondary }}>${pr}</span>
            </div>
          ))}
          <div style={{ marginTop: 6, fontSize: 12, color: t.accent, fontWeight: 700 }}>↓ Save $0.80 at GreenGrocer</div>
        </div>
      </div>
    );
  }
  return (
    <div style={box}>
      <div style={{ width: 280, display: 'flex', flexDirection: 'column', gap: 10 }}>
        <div style={{ alignSelf: 'flex-end', background: t.accent, color: '#fff', padding: '10px 14px', borderRadius: '16px 16px 4px 16px', fontSize: 14, fontWeight: 500, maxWidth: 200 }}>I want to cook minestrone soup 🍲</div>
        <div style={{ alignSelf: 'flex-start', background: t.card, color: t.label, padding: '12px 14px', borderRadius: '16px 16px 16px 4px', fontSize: 13.5, lineHeight: 1.45, boxShadow: t.shadow, maxWidth: 230 }}>
          Here's your list — 11 ingredients across 3 stores. <b style={{ color: t.accent }}>Cheapest total: $21.40</b> 🌱
        </div>
      </div>
    </div>
  );
}

Object.assign(window, { Onboarding, AppMark });
