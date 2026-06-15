// screen-paywall.jsx — freemium upgrade (Apple subscription styling)

function Paywall({ t, onClose }) {
  const [plan, setPlan] = useState('year');
  const [done, setDone] = useState(false);
  const features = [
    { icon: 'camera', title: 'Unlimited receipt scans', sub: 'Free plan stops at 5 / month' },
    { icon: 'bolt', title: 'Live prices & price-drop alerts', sub: 'Get pinged when staples get cheaper' },
    { icon: 'chart', title: 'Full price history & trends', sub: 'Every product, every store, forever' },
    { icon: 'route', title: 'Multi-store route optimisation', sub: 'Cheapest basket across your area' },
    { icon: 'sparkles', title: 'Unlimited Sage meal plans', sub: 'Recipes, lists & weekly planning' },
    { icon: 'shield', title: 'Household sharing', sub: 'Up to 5 family members, one plan' },
  ];
  const plans = {
    month: { label: 'Monthly', price: '$4.99', per: '/month', note: '' },
    year:  { label: 'Yearly', price: '$39.99', per: '/year', note: 'Save 33% · $3.33/mo', best: true },
  };

  if (done) return <PurchaseSuccess t={t} plan={plans[plan]} onClose={onClose} />;

  return (
    <div style={{ position: 'absolute', inset: 0, zIndex: 170, background: t.bg, display: 'flex', flexDirection: 'column' }}>
      <div style={{ position: 'absolute', top: 0, left: 0, right: 0, zIndex: 12, pointerEvents: 'none' }}><IOSStatusBar dark={true} /></div>
      {/* close */}
      <button onClick={onClose} style={{ position: 'absolute', top: 56, right: 18, zIndex: 10, width: 32, height: 32, borderRadius: 16, border: 'none', background: t.fillStrong, display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer' }}>
        <Icon name="x" size={18} color={t.secondary} stroke={2.4} />
      </button>

      <div style={{ flex: 1, overflowY: 'auto' }}>
        {/* hero */}
        <div style={{ background: 'linear-gradient(165deg,#1a1205,#0a0a0c)', padding: '92px 24px 30px', textAlign: 'center', position: 'relative', overflow: 'hidden' }}>
          <div style={{ position: 'absolute', top: -30, left: '50%', transform: 'translateX(-50%)', width: 220, height: 220, borderRadius: 110, background: 'radial-gradient(circle, rgba(232,178,58,0.35), transparent 70%)' }} />
          <div style={{ position: 'relative' }}>
            <div style={{ width: 72, height: 72, borderRadius: 20, background: 'linear-gradient(155deg,#F2C661,#C98A1E)', display: 'flex', alignItems: 'center', justifyContent: 'center', margin: '0 auto 18px', boxShadow: '0 12px 30px rgba(201,138,30,0.5)' }}>
              <Icon name="crown" size={38} color="#fff" fill />
            </div>
            <div style={{ display: 'inline-flex', alignItems: 'center', gap: 6 }}>
              <span style={{ color: '#fff', fontSize: 26, fontWeight: 850, letterSpacing: -0.5 }}>Grocery Saver</span>
              <span style={{ background: 'linear-gradient(155deg,#F2C661,#C98A1E)', color: '#3a2600', fontSize: 13, fontWeight: 850, padding: '3px 9px', borderRadius: 8 }}>PREMIUM</span>
            </div>
            <div style={{ color: 'rgba(255,255,255,0.7)', fontSize: 15.5, marginTop: 10, lineHeight: 1.45 }}>Members save <b style={{ color: '#F2C661' }}>$280 / year</b> on average.<br/>Unlock the full money-saving engine.</div>
          </div>
        </div>

        {/* features */}
        <div style={{ padding: '22px 18px 8px', display: 'flex', flexDirection: 'column', gap: 4 }}>
          {features.map((f, k) => (
            <div key={k} style={{ display: 'flex', alignItems: 'center', gap: 13, padding: '11px 4px' }}>
              <div style={{ width: 40, height: 40, borderRadius: 11, background: t.accentSoft, display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
                <Icon name={f.icon} size={21} color={t.accent} stroke={2.1} />
              </div>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 15.5, fontWeight: 700, color: t.label }}>{f.title}</div>
                <div style={{ fontSize: 12.5, color: t.secondary }}>{f.sub}</div>
              </div>
              <Icon name="check-circle" size={22} color={t.accent} fill />
            </div>
          ))}
        </div>

        {/* plans */}
        <div style={{ padding: '14px 18px 24px', display: 'flex', flexDirection: 'column', gap: 11 }}>
          {Object.entries(plans).map(([id, p]) => {
            const sel = plan === id;
            return (
              <button key={id} onClick={() => setPlan(id)} style={{
                position: 'relative', textAlign: 'left', cursor: 'pointer', borderRadius: 16,
                border: sel ? `2px solid ${t.accent}` : `2px solid ${t.separator}`,
                background: sel ? t.accentSoft : t.card, padding: '15px 16px',
                display: 'flex', alignItems: 'center', gap: 13, fontFamily: SF,
              }}>
                <div style={{ width: 22, height: 22, borderRadius: 11, border: sel ? 'none' : `2px solid ${t.quaternary}`, background: sel ? t.accent : 'transparent', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
                  {sel && <Icon name="check" size={13} color="#fff" stroke={3} />}
                </div>
                <div style={{ flex: 1 }}>
                  <div style={{ fontSize: 16, fontWeight: 750, color: t.label }}>{p.label}</div>
                  {p.note && <div style={{ fontSize: 12.5, fontWeight: 600, color: t.accent }}>{p.note}</div>}
                </div>
                <div style={{ textAlign: 'right' }}>
                  <div style={{ fontSize: 18, fontWeight: 820, color: t.label, fontFamily: MONO }}>{p.price}</div>
                  <div style={{ fontSize: 11.5, color: t.secondary }}>{p.per}</div>
                </div>
                {p.best && <div style={{ position: 'absolute', top: -10, right: 14, background: `linear-gradient(155deg,${t.gold},#C98A1E)`, color: '#fff', fontSize: 10.5, fontWeight: 850, padding: '3px 9px', borderRadius: 7, letterSpacing: 0.3 }}>BEST VALUE</div>}
              </button>
            );
          })}
        </div>
      </div>

      {/* CTA */}
      <div style={{ padding: '14px 18px 36px', background: t.bg, boxShadow: t.mode==='dark'?'none':'0 -1px 0 '+t.separator }}>
        <Button t={t} full onClick={() => setDone(true)}>Start 7-day Free Trial</Button>
        <div style={{ textAlign: 'center', fontSize: 11.5, color: t.tertiary, marginTop: 10, lineHeight: 1.5 }}>
          Then {plans[plan].price}{plans[plan].per}. Cancel anytime in Settings.<br/>
          <span style={{ color: t.secondary }}>Restore Purchases</span> · Terms · Privacy
        </div>
      </div>
    </div>
  );
}

function PurchaseSuccess({ t, plan, onClose }) {
  const [shown, setShown] = useState(false);
  useEffect(() => { const x = setTimeout(() => setShown(true), 60); return () => clearTimeout(x); }, []);
  return (
    <div style={{ position: 'absolute', inset: 0, zIndex: 170, background: t.bg, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', padding: 30, textAlign: 'center' }}>
      <div style={{ width: 96, height: 96, borderRadius: 24, background: 'linear-gradient(155deg,#F2C661,#C98A1E)', display: 'flex', alignItems: 'center', justifyContent: 'center', boxShadow: '0 16px 40px rgba(201,138,30,0.5)', transform: shown ? 'scale(1)' : 'scale(0.3)', transition: 'transform .5s cubic-bezier(.2,1.3,.4,1)' }}>
        <Icon name="crown" size={50} color="#fff" fill />
      </div>
      <div style={{ fontSize: 27, fontWeight: 850, color: t.label, marginTop: 26, letterSpacing: -0.5 }}>You're Premium! 🎉</div>
      <div style={{ fontSize: 16, color: t.secondary, marginTop: 10, lineHeight: 1.45, maxWidth: 300 }}>Your 7-day free trial is active. Unlimited scans, live prices and Sage meal plans are all unlocked.</div>
      <div style={{ marginTop: 36, width: '100%', maxWidth: 320 }}>
        <Button t={t} full onClick={onClose}>Start saving more</Button>
      </div>
    </div>
  );
}

Object.assign(window, { Paywall });
