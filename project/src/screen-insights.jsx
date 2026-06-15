// screen-insights.jsx — Compare prices + Savings history

function Insights({ t, nav, seg, setSeg }) {
  return (
    <ScreenScroll t={t} grad>
      <div style={{ paddingTop: 6, marginBottom: 14 }}>
        <div style={{ fontSize: 30, fontWeight: 820, color: t.label, letterSpacing: -0.7 }}>Insights</div>
      </div>
      <div style={{ marginBottom: 18 }}>
        <Segmented t={t} value={seg} onChange={setSeg} options={[{ id: 'compare', label: 'Compare prices' }, { id: 'history', label: 'History' }]} />
      </div>
      {seg === 'compare' ? <CompareList t={t} nav={nav} /> : <History t={t} nav={nav} />}
    </ScreenScroll>
  );
}

function CompareList({ t, nav }) {
  const products = Object.keys(COMPARE);
  return (
    <div>
      {/* search */}
      <div style={{ display: 'flex', alignItems: 'center', gap: 8, background: t.fill, borderRadius: 12, padding: '10px 13px', marginBottom: 18 }}>
        <Icon name="search" size={18} color={t.tertiary} />
        <span style={{ color: t.tertiary, fontSize: 16 }}>Search a product to compare</span>
      </div>

      <SectionHead t={t} title="Tracked for you" />
      <div style={{ display: 'flex', flexDirection: 'column', gap: 12 }}>
        {products.map(p => {
          const d = COMPARE[p];
          const sorted = [...d.prices].sort((a, b) => a.price - b.price);
          const best = sorted[0]; const you = d.prices.find(x => x.you);
          const save = you ? you.price - best.price : 0;
          return (
            <Card key={p} t={t} pad={15} onClick={() => nav.compare(p)}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
                <div style={{ flex: 1 }}>
                  <div style={{ fontSize: 16.5, fontWeight: 750, color: t.label }}>{p}</div>
                  <div style={{ fontSize: 12.5, color: t.secondary, marginTop: 1 }}>{d.cat} · {d.unit}</div>
                </div>
                <Icon name="chevron-right" size={18} color={t.tertiary} />
              </div>
              <div style={{ display: 'flex', alignItems: 'center', gap: 10, marginTop: 13 }}>
                <StoreBadge store={best.store} size={32} radius={9} t={t} />
                <div style={{ flex: 1 }}>
                  <div style={{ fontSize: 12, color: t.secondary }}>Cheapest · {STORES[best.store].name}</div>
                  <div style={{ fontSize: 15, fontWeight: 750, color: t.accent, fontFamily: MONO }}>{money(best.price)}</div>
                </div>
                {save > 0.001 && (
                  <div style={{ background: t.accentSoft, padding: '6px 11px', borderRadius: 10, textAlign: 'center' }}>
                    <div style={{ fontSize: 14, fontWeight: 800, color: t.accentText, fontFamily: MONO }}>−{money(save)}</div>
                    <div style={{ fontSize: 10, fontWeight: 600, color: t.accentText, opacity: 0.8 }}>vs you pay</div>
                  </div>
                )}
              </div>
            </Card>
          );
        })}
      </div>
    </div>
  );
}

// ── Compare detail (overlay) ───────────────────────────────────
function CompareDetail({ t, product, onClose, onAddList }) {
  const d = COMPARE[product];
  if (!d) return null;
  const sorted = [...d.prices].sort((a, b) => a.price - b.price);
  const max = Math.max(...d.prices.map(p => p.price));
  const min = Math.min(...d.prices.map(p => p.price));
  const best = sorted[0]; const you = d.prices.find(x => x.you);
  const save = you ? you.price - best.price : 0;

  return (
    <div style={{ position: 'absolute', inset: 0, zIndex: 140, background: t.bg, display: 'flex', flexDirection: 'column' }}>
      <FlowHeader t={t} title="Price compare" onClose={onClose} />
      <div style={{ flex: 1, overflowY: 'auto', padding: '0 18px 30px' }}>
        <div style={{ marginBottom: 6 }}>
          <div style={{ fontSize: 26, fontWeight: 820, color: t.label, letterSpacing: -0.5 }}>{product}</div>
          <div style={{ fontSize: 14, color: t.secondary }}>{d.cat} · {d.unit}</div>
        </div>

        {/* best price hero */}
        <Card t={t} pad={18} style={{ margin: '16px 0', background: `linear-gradient(150deg, ${t.accent}, ${t.accentDeep})`, boxShadow: `0 14px 30px ${t.accent}44` }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>
            <div style={{ width: 52, height: 52, borderRadius: 14, background: 'rgba(255,255,255,0.2)', display: 'flex', alignItems: 'center', justifyContent: 'center', color: '#fff', fontWeight: 800, fontSize: 18 }}>{STORES[best.store].short}</div>
            <div style={{ flex: 1 }}>
              <div style={{ color: 'rgba(255,255,255,0.85)', fontSize: 13, fontWeight: 600 }}>Best price · {STORES[best.store].name}</div>
              <div style={{ color: '#fff', fontSize: 30, fontWeight: 850, fontFamily: MONO, letterSpacing: -1 }}>{money(best.price)}</div>
            </div>
            {save > 0.001 && (
              <div style={{ textAlign: 'right' }}>
                <div style={{ color: '#fff', fontSize: 20, fontWeight: 850, fontFamily: MONO }}>−{money(save)}</div>
                <div style={{ color: 'rgba(255,255,255,0.85)', fontSize: 11, fontWeight: 600 }}>vs you pay</div>
              </div>
            )}
          </div>
        </Card>

        {/* bars per store */}
        <SectionHead t={t} title="Every store" />
        <Card t={t} pad={16} style={{ marginBottom: 16 }}>
          {sorted.map((p, k) => {
            const w = ((p.price - min) / (max - min || 1)) * 0.62 + 0.30; // 30%-92%
            const isBest = k === 0;
            return (
              <div key={p.store} style={{ display: 'flex', alignItems: 'center', gap: 11, marginBottom: k < sorted.length - 1 ? 15 : 0 }}>
                <StoreBadge store={p.store} size={30} radius={9} t={t} />
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: 6, marginBottom: 5 }}>
                    <span style={{ fontSize: 13.5, fontWeight: 650, color: t.label }}>{STORES[p.store].name}</span>
                    {isBest && <span style={{ fontSize: 9.5, fontWeight: 800, color: '#fff', background: t.accent, padding: '1px 6px', borderRadius: 6 }}>CHEAPEST</span>}
                    {p.you && <span style={{ fontSize: 9.5, fontWeight: 800, color: t.secondary, background: t.fill, padding: '1px 6px', borderRadius: 6 }}>YOU</span>}
                    {p.note && <span style={{ fontSize: 11, color: t.tertiary }}>· {p.note}</span>}
                  </div>
                  <div style={{ height: 9, borderRadius: 5, background: t.fill, overflow: 'hidden' }}>
                    <div style={{ width: `${w * 100}%`, height: '100%', borderRadius: 5, background: isBest ? `linear-gradient(90deg,${t.accent},${t.up})` : p.you ? t.tertiary : t.quaternary }} />
                  </div>
                </div>
                <span style={{ fontSize: 15, fontWeight: 750, color: isBest ? t.accent : t.label, fontFamily: MONO, width: 52, textAlign: 'right' }}>{money(p.price)}</span>
              </div>
            );
          })}
        </Card>

        {/* your price trend */}
        <SectionHead t={t} title="What you've paid" />
        <Card t={t} pad={16} style={{ marginBottom: 16 }}>
          <div style={{ display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between', marginBottom: 10 }}>
            <div>
              <div style={{ fontSize: 12.5, color: t.secondary }}>Your average</div>
              <div style={{ fontSize: 22, fontWeight: 820, color: t.label, fontFamily: MONO }}>{money(d.yourAvg)}</div>
            </div>
            <Sparkline data={d.trend} w={150} h={48} t={t} fill color={t.down} />
          </div>
          <div style={{ fontSize: 12.5, color: t.secondary }}>Last 7 purchases · you tend to pay <b style={{ color: t.down }}>{money(d.yourAvg - best.price)} more</b> than the cheapest option.</div>
        </Card>

        {/* premium teaser */}
        <div style={{ display: 'flex', alignItems: 'center', gap: 10, background: t.gold + '18', borderRadius: 14, padding: '12px 14px' }}>
          <Icon name="lock" size={18} color={t.gold} fill />
          <span style={{ flex: 1, fontSize: 13, color: t.label, fontWeight: 600 }}>Premium shows live prices & price-drop alerts</span>
        </div>
      </div>

      <div style={{ padding: '12px 18px 40px', background: t.bg }}>
        <Button t={t} full onClick={() => onAddList(product)} icon="plus">Add to shopping list</Button>
      </div>
    </div>
  );
}

// ── History ────────────────────────────────────────────────────
function History({ t, nav }) {
  const s = STATS;
  const maxSpend = Math.max(...s.months.map(m => m.spend));
  const donut = (() => {
    let acc = 0; const stops = s.categories.map(c => { const from = acc; acc += c.pct; return `${c.color} ${from}% ${acc}%`; });
    return `conic-gradient(${stops.join(',')})`;
  })();
  return (
    <div>
      {/* spend chart */}
      <SectionHead t={t} title="Monthly spend" />
      <Card t={t} pad={18} style={{ marginBottom: 16 }}>
        <div style={{ display: 'flex', alignItems: 'baseline', gap: 8, marginBottom: 16 }}>
          <span style={{ fontSize: 26, fontWeight: 820, color: t.label, fontFamily: MONO }}>$138</span>
          <span style={{ fontSize: 13, color: t.secondary }}>so far in June</span>
          <span style={{ marginLeft: 'auto', fontSize: 13, fontWeight: 700, color: t.accent, display: 'inline-flex', alignItems: 'center', gap: 3 }}><Icon name="trend-down" size={14} color={t.accent} stroke={2.4} /> 12% lower</span>
        </div>
        <div style={{ display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between', height: 130, gap: 10 }}>
          {s.months.map((m, k) => {
            const h = (m.spend / maxSpend) * 110;
            const sh = (m.saved / maxSpend) * 110;
            const isLast = k === s.months.length - 1;
            return (
              <div key={m.m} style={{ flex: 1, display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 7 }}>
                <div style={{ width: '100%', maxWidth: 30, height: h, borderRadius: 7, overflow: 'hidden', display: 'flex', flexDirection: 'column', justifyContent: 'flex-end', background: isLast ? t.accentSoft : t.fill, position: 'relative' }}>
                  <div style={{ height: sh, background: t.up, opacity: 0.85 }} title="saved" />
                  <div style={{ position: 'absolute', inset: 0, borderRadius: 7, border: isLast ? `1.5px solid ${t.accent}` : 'none' }} />
                </div>
                <span style={{ fontSize: 11, color: isLast ? t.label : t.secondary, fontWeight: isLast ? 700 : 500 }}>{m.m}</span>
              </div>
            );
          })}
        </div>
        <div style={{ display: 'flex', gap: 16, marginTop: 14, justifyContent: 'center' }}>
          <Legend t={t} color={t.fill} label="Spent" border={t.quaternary} />
          <Legend t={t} color={t.up} label="Saved" />
        </div>
      </Card>

      {/* category donut */}
      <SectionHead t={t} title="Where it goes" />
      <Card t={t} pad={18} style={{ marginBottom: 16 }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: 20 }}>
          <div style={{ position: 'relative', width: 116, height: 116, flexShrink: 0 }}>
            <div style={{ width: 116, height: 116, borderRadius: 58, background: donut }} />
            <div style={{ position: 'absolute', inset: 16, borderRadius: 42, background: t.card, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center' }}>
              <span style={{ fontSize: 11, color: t.secondary }}>This month</span>
              <span style={{ fontSize: 16, fontWeight: 800, color: t.label, fontFamily: MONO }}>$138</span>
            </div>
          </div>
          <div style={{ flex: 1, display: 'flex', flexDirection: 'column', gap: 7 }}>
            {s.categories.map(c => (
              <div key={c.name} style={{ display: 'flex', alignItems: 'center', gap: 8 }}>
                <div style={{ width: 10, height: 10, borderRadius: 3, background: c.color }} />
                <span style={{ fontSize: 13, color: t.label, flex: 1 }}>{c.name}</span>
                <span style={{ fontSize: 13, fontWeight: 700, color: t.secondary, fontFamily: MONO }}>{c.pct}%</span>
              </div>
            ))}
          </div>
        </div>
      </Card>

      {/* all receipts */}
      <SectionHead t={t} title="All receipts" />
      <Card t={t} pad={0}>
        {RECEIPTS.map((r, k) => {
          const st = STORES[r.store];
          return (
            <div key={r.id} onClick={() => nav.receipt(r.id)} style={{ display: 'flex', alignItems: 'center', gap: 13, padding: '13px 15px', cursor: 'pointer', position: 'relative' }}>
              <StoreBadge store={r.store} size={38} t={t} />
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 15.5, fontWeight: 650, color: t.label }}>{st.name}</div>
                <div style={{ fontSize: 12.5, color: t.secondary }}>{r.date}</div>
              </div>
              <div style={{ textAlign: 'right' }}>
                <div style={{ fontSize: 15.5, fontWeight: 750, color: t.label, fontFamily: MONO }}>{money(r.total)}</div>
                <div style={{ fontSize: 12, fontWeight: 700, color: t.accent }}>saved {money(r.saved)}</div>
              </div>
              {k < RECEIPTS.length - 1 && <div style={{ position: 'absolute', left: 66, right: 0, bottom: 0, height: 0.5, background: t.separator }} />}
            </div>
          );
        })}
      </Card>
    </div>
  );
}

function Legend({ t, color, label, border }) {
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
      <div style={{ width: 12, height: 12, borderRadius: 4, background: color, border: border ? `1px solid ${border}` : 'none' }} />
      <span style={{ fontSize: 12, color: t.secondary }}>{label}</span>
    </div>
  );
}

Object.assign(window, { Insights, CompareDetail });
