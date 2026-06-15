// screen-scan-result.jsx — parsed receipt result, low-confidence prompts, saved success

function FlowHeader({ t, title, onBack, onClose }) {
  return (
    <div style={{ paddingTop: 54, paddingBottom: 8, display: 'flex', alignItems: 'center', justifyContent: 'space-between', padding: '54px 14px 8px', flexShrink: 0 }}>
      {onBack ? (
        <button onClick={onBack} style={{ display: 'flex', alignItems: 'center', gap: 2, background: 'none', border: 'none', cursor: 'pointer', color: t.accent, fontSize: 17, fontWeight: 500, padding: '4px 6px' }}>
          <Icon name="chevron-left" size={20} color={t.accent} stroke={2.4} /> Camera
        </button>
      ) : <div style={{ width: 80 }} />}
      <div style={{ fontSize: 17, fontWeight: 700, color: t.label }}>{title}</div>
      <button onClick={onClose} style={{ width: 30, height: 30, borderRadius: 15, border: 'none', background: t.fill, display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer', marginRight: 8 }}>
        <Icon name="x" size={16} color={t.secondary} stroke={2.4} />
      </button>
    </div>
  );
}

function ResultStage({ t, onClose, onSave }) {
  const r = RECEIPTS[0];
  const st = STORES[r.store];
  // two low-confidence items
  const [conf, setConf] = useState({}); // id -> true when resolved
  const lowConf = { 7: { read: 'Basl', guess: 'Basil' }, 8: { read: 'Sea Sait', guess: 'Sea Salt' } };
  const [openEdit, setOpenEdit] = useState(null);
  const unresolved = Object.keys(lowConf).filter(k => !conf[k]).length;

  const subtotal = r.total - r.tax;

  return (
    <div style={{ position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column', background: t.bg }}>
      <FlowHeader t={t} title="Review items" onClose={onClose} />
      <div style={{ flex: 1, overflowY: 'auto', padding: '0 18px 20px' }}>
        {/* store summary */}
        <Card t={t} pad={16} style={{ marginBottom: 14 }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 13 }}>
            <StoreBadge store={r.store} size={48} radius={13} t={t} />
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 19, fontWeight: 750, color: t.label }}>{st.name}</div>
              <div style={{ display: 'flex', alignItems: 'center', gap: 5, color: t.secondary, fontSize: 13, marginTop: 2 }}>
                <Icon name="location" size={13} color={t.secondary} /> {r.location}
              </div>
            </div>
            <div style={{ textAlign: 'right' }}>
              <div style={{ fontSize: 22, fontWeight: 820, color: t.label, fontFamily: MONO, letterSpacing: -0.5 }}>{money(r.total)}</div>
              <div style={{ fontSize: 12, color: t.secondary }}>{r.date.split(' · ')[0]}</div>
            </div>
          </div>
        </Card>

        {/* needs review banner */}
        {unresolved > 0 && (
          <div style={{ background: t.warn + '1c', borderRadius: 14, padding: '12px 14px', display: 'flex', alignItems: 'center', gap: 10, marginBottom: 14 }}>
            <Icon name="warning" size={20} color={t.warn} />
            <div style={{ flex: 1, fontSize: 13.5, fontWeight: 600, color: t.label }}>{unresolved} item{unresolved>1?'s':''} couldn't be read clearly — tap to confirm</div>
          </div>
        )}

        {/* items */}
        <div style={{ fontSize: 13, fontWeight: 700, color: t.secondary, margin: '0 4px 8px', textTransform: 'uppercase', letterSpacing: 0.3 }}>{r.lines.length} items</div>
        <Card t={t} pad={0} style={{ marginBottom: 14 }}>
          {r.lines.map((l, k) => {
            const lc = lowConf[k]; const resolved = conf[k]; const flagged = lc && !resolved;
            const isOpen = openEdit === k;
            return (
              <div key={k} style={{ position: 'relative' }}>
                <div onClick={() => flagged && setOpenEdit(isOpen ? null : k)} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '12px 15px', cursor: flagged ? 'pointer' : 'default' }}>
                  <div style={{ flex: 1 }}>
                    <div style={{ fontSize: 15.5, fontWeight: 600, color: flagged ? t.warn : t.label, display: 'flex', alignItems: 'center', gap: 6 }}>
                      {resolved ? lc.guess : (lc ? lc.read : l.name)}
                      {flagged && <span style={{ fontSize: 11, fontWeight: 700, color: t.warn, background: t.warn + '22', padding: '2px 7px', borderRadius: 7 }}>CHECK</span>}
                      {resolved && <Icon name="check-circle" size={15} color={t.accent} fill />}
                    </div>
                    <div style={{ fontSize: 12.5, color: t.secondary, marginTop: 1 }}>{l.qty} · {l.cat}</div>
                  </div>
                  <div style={{ fontSize: 15.5, fontWeight: 700, color: t.label, fontFamily: MONO }}>{money(l.price)}</div>
                </div>
                {isOpen && (
                  <div style={{ padding: '0 15px 14px', background: t.fill }}>
                    <div style={{ fontSize: 12.5, color: t.secondary, padding: '10px 0 8px' }}>We read “<b style={{ color: t.warn }}>{lc.read}</b>” — did you mean:</div>
                    <div style={{ display: 'flex', gap: 8 }}>
                      <input defaultValue={lc.guess} style={{ flex: 1, border: `1px solid ${t.separator}`, background: t.card, borderRadius: 10, padding: '10px 12px', fontSize: 15, color: t.label, fontFamily: SF, outline: 'none' }} />
                      <Button t={t} size="sm" onClick={() => { setConf(c => ({ ...c, [k]: true })); setOpenEdit(null); }}>Confirm</Button>
                    </div>
                  </div>
                )}
                {k < r.lines.length - 1 && <div style={{ position: 'absolute', left: 15, right: 0, bottom: 0, height: 0.5, background: t.separator }} />}
              </div>
            );
          })}
        </Card>

        {/* totals */}
        <Card t={t} pad={16}>
          {[['Subtotal', subtotal], ['Tax', r.tax]].map(([lbl, v]) => (
            <div key={lbl} style={{ display: 'flex', justifyContent: 'space-between', fontSize: 14.5, color: t.secondary, marginBottom: 8 }}>
              <span>{lbl}</span><span style={{ fontFamily: MONO }}>{money(v)}</span>
            </div>
          ))}
          <div style={{ height: 0.5, background: t.separator, margin: '4px 0 10px' }} />
          <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: 18, fontWeight: 800, color: t.label }}>
            <span>Total</span><span style={{ fontFamily: MONO }}>{money(r.total)}</span>
          </div>
        </Card>
      </div>

      {/* sticky save */}
      <div style={{ padding: '12px 18px 40px', background: t.bg, boxShadow: t.mode==='dark' ? 'none' : '0 -1px 0 ' + t.separator }}>
        <Button t={t} full onClick={onSave} icon={unresolved ? 'check' : 'check-circle'}>
          {unresolved ? `Confirm remaining & save` : 'Save to account'}
        </Button>
      </div>
    </div>
  );
}

function SavedStage({ t, onClose }) {
  const [shown, setShown] = useState(false);
  useEffect(() => { const x = setTimeout(() => setShown(true), 60); return () => clearTimeout(x); }, []);
  return (
    <div style={{ position: 'absolute', inset: 0, background: t.bg, display: 'flex', flexDirection: 'column', alignItems: 'center', padding: '0 26px', overflow: 'hidden' }}>
      {/* confetti dots */}
      {shown && [...Array(14)].map((_, i) => (
        <div key={i} style={{
          position: 'absolute', top: 120, left: `${8 + (i * 6.4) % 84}%`,
          width: 8, height: 8, borderRadius: i % 3 === 0 ? 4 : 1,
          background: [t.accent, t.up, t.gold, '#3A8DDE'][i % 4],
          animation: `gsFall ${1.6 + (i % 5) * 0.25}s ease-in ${(i % 6) * 0.1}s forwards`, opacity: 0,
        }} />
      ))}
      <div style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', textAlign: 'center' }}>
        <div style={{ width: 96, height: 96, borderRadius: 48, background: `linear-gradient(155deg,${t.accent},${t.accentDeep})`, display: 'flex', alignItems: 'center', justifyContent: 'center', boxShadow: `0 16px 40px ${t.accent}66`, transform: shown ? 'scale(1)' : 'scale(0.3)', transition: 'transform .5s cubic-bezier(.2,1.3,.4,1)' }}>
          <Icon name="check" size={52} color="#fff" stroke={3} />
        </div>
        <div style={{ fontSize: 27, fontWeight: 820, color: t.label, letterSpacing: -0.6, marginTop: 26 }}>Receipt saved</div>
        <div style={{ fontSize: 16, color: t.secondary, marginTop: 8, lineHeight: 1.45, maxWidth: 290 }}>9 items added to your history at FreshMart.</div>

        {/* savings callouts */}
        <div style={{ width: '100%', marginTop: 26, display: 'flex', flexDirection: 'column', gap: 11 }}>
          <Card t={t} pad={15} style={{ display: 'flex', alignItems: 'center', gap: 13, textAlign: 'left' }}>
            <div style={{ width: 44, height: 44, borderRadius: 12, background: t.accentSoft, display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}><Icon name="trend-down" size={22} color={t.accent} stroke={2.3} /></div>
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 15.5, fontWeight: 750, color: t.label }}>You saved $4.20 this trip</div>
              <div style={{ fontSize: 13, color: t.secondary }}>vs. average price near you</div>
            </div>
          </Card>
          <Card t={t} pad={15} style={{ display: 'flex', alignItems: 'center', gap: 13, textAlign: 'left' }}>
            <div style={{ width: 44, height: 44, borderRadius: 12, background: '#3A8DDE22', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}><Icon name="route" size={22} color="#3A8DDE" stroke={2.2} /></div>
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 15.5, fontWeight: 750, color: t.label }}>3 items are cheaper elsewhere</div>
              <div style={{ fontSize: 13, color: t.secondary }}>Could save $2.40 next time — see switches</div>
            </div>
          </Card>
          <div style={{ display: 'inline-flex', alignSelf: 'center', alignItems: 'center', gap: 6, background: t.gold + '22', padding: '8px 14px', borderRadius: 11, marginTop: 2 }}>
            <Icon name="star" size={16} color={t.gold} fill />
            <span style={{ fontSize: 13.5, fontWeight: 700, color: t.label }}>+12 pts toward Bargain Pro</span>
          </div>
        </div>
      </div>
      <div style={{ width: '100%', paddingBottom: 40, display: 'flex', flexDirection: 'column', gap: 10 }}>
        <Button t={t} full onClick={() => onClose('insights')} variant="soft" icon="chart">See cheaper options</Button>
        <Button t={t} full onClick={() => onClose('home')} icon="check">Done</Button>
      </div>
    </div>
  );
}

Object.assign(window, { FlowHeader, ResultStage, SavedStage });
