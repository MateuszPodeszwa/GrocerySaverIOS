// screen-list.jsx — routed shopping list (Sage-built)

function ShoppingList({ t, nav, justAdded }) {
  // stateful checked items
  const [groups, setGroups] = useState(() => LIST.map(g => ({ ...g, items: g.items.map(i => ({ ...i })) })));
  const [mode, setMode] = useState('cheapest');

  const toggle = (gi, ii) => setGroups(gs => gs.map((g, x) => x !== gi ? g : { ...g, items: g.items.map((it, y) => y !== ii ? it : { ...it, done: !it.done }) }));

  const allItems = groups.flatMap(g => g.items);
  const total = allItems.reduce((a, i) => a + i.price, 0);
  const picked = allItems.filter(i => i.done).length;
  const singleStoreCost = total + 3.40;

  return (
    <ScreenScroll t={t} grad>
      <div style={{ paddingTop: 6, display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: 14 }}>
        <div style={{ fontSize: 30, fontWeight: 820, color: t.label, letterSpacing: -0.7 }}>Shopping list</div>
        <IconBtn t={t} icon="plus" onClick={() => {}} />
      </div>

      {justAdded && (
        <div style={{ display: 'flex', alignItems: 'center', gap: 9, background: t.accentSoft, borderRadius: 13, padding: '11px 14px', marginBottom: 14 }}>
          <Icon name="sparkles" size={18} color={t.accent} />
          <span style={{ fontSize: 13.5, fontWeight: 600, color: t.accentText }}>{justAdded}</span>
        </div>
      )}

      {/* summary */}
      <Card t={t} pad={18} style={{ marginBottom: 14 }}>
        <div style={{ display: 'flex', alignItems: 'flex-end', justifyContent: 'space-between' }}>
          <div>
            <div style={{ fontSize: 13, color: t.secondary, fontWeight: 600 }}>Cheapest total · {allItems.length} items</div>
            <div style={{ fontSize: 34, fontWeight: 850, color: t.label, fontFamily: MONO, letterSpacing: -1 }}>{money(total)}</div>
          </div>
          <div style={{ textAlign: 'right' }}>
            <div style={{ fontSize: 13, color: t.tertiary, textDecoration: 'line-through', fontFamily: MONO }}>{money(singleStoreCost)}</div>
            <div style={{ display: 'inline-flex', alignItems: 'center', gap: 4, background: t.accentSoft, padding: '4px 9px', borderRadius: 9, marginTop: 4 }}>
              <Icon name="trend-down" size={13} color={t.accent} stroke={2.4} />
              <span style={{ fontSize: 12.5, fontWeight: 800, color: t.accentText, fontFamily: MONO }}>save $3.40</span>
            </div>
          </div>
        </div>
        {/* progress */}
        <div style={{ height: 8, borderRadius: 4, background: t.fill, overflow: 'hidden', marginTop: 16 }}>
          <div style={{ width: `${(picked/allItems.length)*100}%`, height: '100%', borderRadius: 4, background: t.accent, transition: 'width .3s' }} />
        </div>
        <div style={{ fontSize: 12.5, color: t.secondary, marginTop: 7 }}>{picked} of {allItems.length} picked up</div>
      </Card>

      {/* routing mode */}
      <div style={{ marginBottom: 18 }}>
        <Segmented t={t} value={mode} onChange={setMode} options={[{ id: 'cheapest', label: 'Cheapest · 3 stops' }, { id: 'single', label: 'One store' }]} />
        {mode === 'single' && <div style={{ fontSize: 12.5, color: t.warn, marginTop: 8, paddingLeft: 4, display: 'flex', alignItems: 'center', gap: 5 }}><Icon name="warning" size={13} color={t.warn} /> Costs $3.40 more, but saves 2 trips</div>}
      </div>

      {/* groups */}
      <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
        {groups.map((g, gi) => {
          const sub = g.items.reduce((a, i) => a + i.price, 0);
          const st = STORES[g.store];
          return (
            <div key={g.store}>
              <div style={{ display: 'flex', alignItems: 'center', gap: 11, margin: '0 4px 9px' }}>
                <StoreBadge store={g.store} size={34} radius={10} t={t} />
                <div style={{ flex: 1 }}>
                  <div style={{ fontSize: 16, fontWeight: 750, color: t.label }}>{st.name}</div>
                  <div style={{ fontSize: 12, color: t.secondary, display: 'flex', alignItems: 'center', gap: 4 }}><Icon name="location" size={12} color={t.secondary} /> {st.area} · {g.items.length} items</div>
                </div>
                <span style={{ fontSize: 15, fontWeight: 800, color: t.label, fontFamily: MONO }}>{money(sub)}</span>
              </div>
              <Card t={t} pad={0}>
                {g.items.map((it, ii) => (
                  <div key={ii} onClick={() => toggle(gi, ii)} style={{ display: 'flex', alignItems: 'center', gap: 13, padding: '12px 15px', cursor: 'pointer', position: 'relative' }}>
                    <div style={{ width: 24, height: 24, borderRadius: 12, border: it.done ? 'none' : `2px solid ${t.quaternary}`, background: it.done ? t.accent : 'transparent', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0, transition: 'all .15s' }}>
                      {it.done && <Icon name="check" size={15} color="#fff" stroke={3} />}
                    </div>
                    <div style={{ flex: 1 }}>
                      <div style={{ fontSize: 15.5, fontWeight: 600, color: it.done ? t.tertiary : t.label, textDecoration: it.done ? 'line-through' : 'none' }}>{it.name}</div>
                      <div style={{ fontSize: 12, color: t.tertiary }}>{it.qty}</div>
                    </div>
                    <span style={{ fontSize: 15, fontWeight: 700, color: it.done ? t.tertiary : t.label, fontFamily: MONO }}>{money(it.price)}</span>
                    {ii < g.items.length - 1 && <div style={{ position: 'absolute', left: 52, right: 0, bottom: 0, height: 0.5, background: t.separator }} />}
                  </div>
                ))}
              </Card>
            </div>
          );
        })}
      </div>

      <div style={{ marginTop: 18 }}>
        <Button t={t} full variant="fill" icon="route" onClick={() => {}}>Optimize route across stores</Button>
      </div>
    </ScreenScroll>
  );
}

Object.assign(window, { ShoppingList });
