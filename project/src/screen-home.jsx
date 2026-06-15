// screen-home.jsx — gamified savings dashboard

function Home({ t, nav, toggleTheme }) {
  const s = STATS;
  return (
    <ScreenScroll t={t} grad>
      {/* header */}
      <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 14, paddingTop: 6 }}>
        <div>
          <div style={{ fontSize: 15, fontWeight: 600, color: t.secondary }}>Good evening, Alex</div>
          <div style={{ fontSize: 30, fontWeight: 820, color: t.label, letterSpacing: -0.7 }}>Your savings</div>
        </div>
        <div style={{ display: 'flex', gap: 8 }}>
          <IconBtn t={t} icon={t.mode === 'dark' ? 'sun' : 'moon'} onClick={toggleTheme} />
          <div style={{ width: 40, height: 40, borderRadius: 20, background: `linear-gradient(155deg,${t.accent},${t.accentDeep})`, display: 'flex', alignItems: 'center', justifyContent: 'center', color: '#fff', fontWeight: 750, fontSize: 16 }}>A</div>
        </div>
      </div>

      {/* hero savings card */}
      <Card t={t} pad={20} style={{ marginBottom: 14, overflow: 'hidden' }}>
        <div style={{ position: 'absolute', top: -40, right: -30, width: 160, height: 160, borderRadius: 80, background: t.accentSoft, filter: 'blur(8px)' }} />
        <div style={{ display: 'flex', alignItems: 'center', gap: 18, position: 'relative' }}>
          <Ring progress={s.levelProgress} size={108} stroke={11} t={t} color={t.accent}>
            <Icon name="leaf" size={20} color={t.accent} />
            <div style={{ fontSize: 11, fontWeight: 800, color: t.accent, marginTop: 2 }}>LV {s.level}</div>
          </Ring>
          <div style={{ flex: 1 }}>
            <div style={{ fontSize: 13, fontWeight: 600, color: t.secondary }}>Saved this year</div>
            <div style={{ fontSize: 38, fontWeight: 850, color: t.label, letterSpacing: -1, lineHeight: 1.05, fontFamily: MONO }}>${s.savedYear.toFixed(2)}</div>
            <div style={{ display: 'inline-flex', alignItems: 'center', gap: 4, marginTop: 6, background: t.accentSoft, padding: '4px 9px', borderRadius: 9 }}>
              <Icon name="arrow-up" size={13} color={t.accent} stroke={2.6} />
              <span style={{ fontSize: 12.5, fontWeight: 700, color: t.accentText }}>{s.levelName} · {Math.round(s.levelProgress*100)}% to {s.nextLevel}</span>
            </div>
          </div>
        </div>
        {/* mini stats */}
        <div style={{ display: 'flex', gap: 10, marginTop: 18 }}>
          <MiniStat t={t} icon="flame" tint={t.warn} value={`${s.streakWeeks} wks`} label="Streak" />
          <MiniStat t={t} icon="calendar" tint={t.accent} value={money(s.savedMonth)} label="This month" />
          <MiniStat t={t} icon="receipt" tint="#3A8DDE" value={`${RECEIPTS.length}`} label="Receipts" />
        </div>
      </Card>

      {/* monthly goal */}
      <Card t={t} pad={16} style={{ marginBottom: 14 }}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'baseline', marginBottom: 10 }}>
          <span style={{ fontSize: 15, fontWeight: 700, color: t.label }}>June savings goal</span>
          <span style={{ fontSize: 14, fontWeight: 700, color: t.secondary, fontFamily: MONO }}>{money(s.savedMonth)} / ${s.monthGoal}</span>
        </div>
        <div style={{ height: 12, borderRadius: 6, background: t.fill, overflow: 'hidden' }}>
          <div style={{ width: `${(s.savedMonth/s.monthGoal)*100}%`, height: '100%', borderRadius: 6, background: `linear-gradient(90deg,${t.accent},${t.up})`, boxShadow: `0 0 12px ${t.accent}66` }} />
        </div>
        <div style={{ fontSize: 12.5, color: t.secondary, marginTop: 9 }}>${(s.monthGoal - s.savedMonth).toFixed(2)} to go — you're <b style={{ color: t.accent }}>ahead of last month</b> by $5.60 🎉</div>
      </Card>

      {/* free scans (freemium) */}
      <Card t={t} pad={14} style={{ marginBottom: 22, display: 'flex', alignItems: 'center', gap: 13 }} onClick={() => nav.paywall()}>
        <div style={{ width: 42, height: 42, borderRadius: 12, background: `linear-gradient(155deg,${t.gold},#C98A1E)`, display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0 }}>
          <Icon name="crown" size={22} color="#fff" fill />
        </div>
        <div style={{ flex: 1 }}>
          <div style={{ fontSize: 15, fontWeight: 700, color: t.label }}>{s.scansThisMonth} of {s.freeScanLimit} free scans used</div>
          <div style={{ fontSize: 12.5, color: t.secondary }}>Go Premium for unlimited scans & live prices</div>
        </div>
        <div style={{ background: t.accentSoft, color: t.accentText, fontWeight: 700, fontSize: 13, padding: '7px 13px', borderRadius: 10 }}>Upgrade</div>
      </Card>

      {/* smart switches */}
      <SectionHead t={t} title="Smart switches" action="Insights" onAction={() => nav.tab('insights')} />
      <div style={{ display: 'flex', gap: 12, overflowX: 'auto', padding: '2px 4px 8px', margin: '0 -18px', paddingLeft: 18, paddingRight: 18, scrollbarWidth: 'none' }}>
        {SWITCHES.map((sw, k) => (
          <div key={k} onClick={() => nav.compare(sw.product === 'Free-range Eggs' ? 'Free-range Eggs 12ct' : sw.product)} style={{ minWidth: 178, background: t.card, borderRadius: 18, padding: 15, boxShadow: t.shadow, cursor: 'pointer', flexShrink: 0 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 7, marginBottom: 12 }}>
              <StoreBadge store={sw.from} size={30} radius={9} t={t} />
              <Icon name="arrow-right" size={16} color={t.tertiary} />
              <StoreBadge store={sw.to} size={30} radius={9} t={t} />
            </div>
            <div style={{ fontSize: 15, fontWeight: 700, color: t.label, marginBottom: 2 }}>{sw.product}</div>
            <div style={{ fontSize: 12, color: t.secondary, marginBottom: 10 }}>You {sw.freq}</div>
            <div style={{ display: 'inline-flex', alignItems: 'center', gap: 4, background: t.accentSoft, padding: '5px 9px', borderRadius: 9 }}>
              <Icon name="trend-down" size={14} color={t.accent} stroke={2.4} />
              <span style={{ fontSize: 13, fontWeight: 800, color: t.accentText, fontFamily: MONO }}>save ${sw.save.toFixed(2)}</span>
            </div>
          </div>
        ))}
      </div>

      {/* recent receipts */}
      <SectionHead t={t} title="Recent receipts" action="All" onAction={() => nav.tab('insights')} style={{ marginTop: 22 }} />
      <Card t={t} pad={0}>
        {RECEIPTS.slice(0, 4).map((r, k, arr) => {
          const st = STORES[r.store];
          return (
            <div key={r.id} onClick={() => nav.receipt(r.id)} style={{ display: 'flex', alignItems: 'center', gap: 13, padding: '13px 15px', cursor: 'pointer', position: 'relative' }}>
              <StoreBadge store={r.store} size={40} t={t} />
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 16, fontWeight: 650, color: t.label }}>{st.name}</div>
                <div style={{ fontSize: 12.5, color: t.secondary }}>{r.date} · {r.items} items</div>
              </div>
              <div style={{ textAlign: 'right' }}>
                <div style={{ fontSize: 16, fontWeight: 750, color: t.label, fontFamily: MONO }}>{money(r.total)}</div>
                <div style={{ fontSize: 12, fontWeight: 700, color: t.accent }}>saved {money(r.saved)}</div>
              </div>
              {k < arr.length - 1 && <div style={{ position: 'absolute', left: 68, right: 0, bottom: 0, height: 0.5, background: t.separator }} />}
            </div>
          );
        })}
      </Card>
    </ScreenScroll>
  );
}

function MiniStat({ t, icon, tint, value, label }) {
  return (
    <div style={{ flex: 1, background: t.fill, borderRadius: 14, padding: '11px 10px', textAlign: 'center' }}>
      <Icon name={icon} size={18} color={tint} fill={icon === 'flame'} style={{ margin: '0 auto 5px' }} />
      <div style={{ fontSize: 16, fontWeight: 800, color: t.label, fontFamily: MONO, letterSpacing: -0.4 }}>{value}</div>
      <div style={{ fontSize: 11, color: t.secondary, fontWeight: 500 }}>{label}</div>
    </div>
  );
}

function IconBtn({ t, icon, onClick, size = 40 }) {
  return (
    <button onClick={onClick} style={{ width: size, height: size, borderRadius: size/2, border: 'none', cursor: 'pointer', ...glass(t), display: 'flex', alignItems: 'center', justifyContent: 'center', boxShadow: t.shadowSoft }}>
      <Icon name={icon} size={20} color={t.label} stroke={2} />
    </button>
  );
}

Object.assign(window, { Home, MiniStat, IconBtn });
