// screen-receipt.jsx — saved receipt detail overlay

function ReceiptDetail({ t, id, onClose, nav }) {
  const r = RECEIPTS.find(x => x.id === id) || RECEIPTS[0];
  const st = STORES[r.store];
  const lines = r.lines || RECEIPTS[0].lines.slice(0, r.items);
  const subtotal = r.total - r.tax;
  return (
    <div style={{ position: 'absolute', inset: 0, zIndex: 145, background: t.bg, display: 'flex', flexDirection: 'column' }}>
      <FlowHeader t={t} title="Receipt" onClose={onClose} />
      <div style={{ flex: 1, overflowY: 'auto', padding: '0 18px 30px' }}>
        {/* store + map */}
        <Card t={t} pad={0} style={{ marginBottom: 14, overflow: 'hidden' }}>
          {/* striped map placeholder */}
          <div style={{ height: 110, position: 'relative', background: `repeating-linear-gradient(45deg, ${t.fill}, ${t.fill} 10px, ${t.fillStrong} 10px, ${t.fillStrong} 20px)`, display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
            <div style={{ position: 'absolute', fontFamily: MONO, fontSize: 10, color: t.tertiary, top: 10, left: 12 }}>map preview</div>
            <div style={{ width: 40, height: 40, borderRadius: 20, background: st.color, display: 'flex', alignItems: 'center', justifyContent: 'center', boxShadow: '0 6px 16px rgba(0,0,0,0.3)', border: '3px solid #fff' }}>
              <Icon name="location" size={20} color="#fff" fill />
            </div>
          </div>
          <div style={{ padding: 16, display: 'flex', alignItems: 'center', gap: 13 }}>
            <StoreBadge store={r.store} size={46} radius={13} t={t} />
            <div style={{ flex: 1 }}>
              <div style={{ fontSize: 18, fontWeight: 800, color: t.label }}>{st.name}</div>
              <div style={{ fontSize: 13, color: t.secondary }}>{r.location} · {r.date}</div>
            </div>
          </div>
        </Card>

        {/* saved badge */}
        <div style={{ display: 'flex', gap: 11, marginBottom: 14 }}>
          <div style={{ flex: 1, background: t.accentSoft, borderRadius: 16, padding: '14px 16px' }}>
            <div style={{ fontSize: 12.5, color: t.accentText, fontWeight: 600 }}>You saved here</div>
            <div style={{ fontSize: 22, fontWeight: 850, color: t.accent, fontFamily: MONO }}>{money(r.saved)}</div>
          </div>
          <div style={{ flex: 1, background: t.fill, borderRadius: 16, padding: '14px 16px' }}>
            <div style={{ fontSize: 12.5, color: t.secondary, fontWeight: 600 }}>Total spent</div>
            <div style={{ fontSize: 22, fontWeight: 850, color: t.label, fontFamily: MONO }}>{money(r.total)}</div>
          </div>
        </div>

        {/* items */}
        <div style={{ fontSize: 13, fontWeight: 700, color: t.secondary, margin: '0 4px 8px', textTransform: 'uppercase', letterSpacing: 0.3 }}>{lines.length} items</div>
        <Card t={t} pad={0} style={{ marginBottom: 14 }}>
          {lines.map((l, k) => (
            <div key={k} style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '12px 15px', position: 'relative' }}>
              <div style={{ flex: 1 }}>
                <div style={{ fontSize: 15.5, fontWeight: 600, color: t.label }}>{l.name}</div>
                <div style={{ fontSize: 12.5, color: t.secondary }}>{l.qty} · {l.cat}</div>
              </div>
              {l.unit && COMPARE[l.name === 'Oat Milk 1L' ? 'Oat Milk 1L' : '__'] && (
                <span style={{ fontSize: 11, fontWeight: 700, color: t.accent, background: t.accentSoft, padding: '2px 7px', borderRadius: 7 }}>cheaper near</span>
              )}
              <div style={{ fontSize: 15.5, fontWeight: 700, color: t.label, fontFamily: MONO }}>{money(l.price)}</div>
              {k < lines.length - 1 && <div style={{ position: 'absolute', left: 15, right: 0, bottom: 0, height: 0.5, background: t.separator }} />}
            </div>
          ))}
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

      <div style={{ padding: '12px 18px 40px', background: t.bg }}>
        <Button t={t} full variant="soft" icon="trend-down" onClick={() => nav.compare('Oat Milk 1L')}>Find cheaper options</Button>
      </div>
    </div>
  );
}

Object.assign(window, { ReceiptDetail });
