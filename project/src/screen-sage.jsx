// screen-sage.jsx — AI assistant chat that builds a routed shopping list

function SageAvatar({ size = 34 }) {
  return (
    <div style={{ width: size, height: size, borderRadius: size/2, background: 'linear-gradient(150deg,#2BD16E,#0C7C41)', display: 'flex', alignItems: 'center', justifyContent: 'center', flexShrink: 0, boxShadow: '0 2px 8px rgba(12,124,65,0.4)' }}>
      <Icon name="sparkles" size={size * 0.56} color="#fff" />
    </div>
  );
}

function Sage({ t, onBuildList }) {
  const intro = [
    { id: 1, who: 'sage', text: "Hi Alex 👋 I'm Sage. Tell me what you'd like to cook and I'll build a shopping list routed to the cheapest stores near you." },
  ];
  const [msgs, setMsgs] = useState(intro);
  const [input, setInput] = useState('');
  const [focused, setFocused] = useState(false);
  const [typing, setTyping] = useState(false);
  const scrollRef = useRef(null);
  const chips = ['🍲 Cook minestrone soup', "🥗 3 cheap dinners this week", '🛒 What\u2019s on sale?'];

  const listTotal = LIST.reduce((s, g) => s + g.items.reduce((a, i) => a + i.price, 0), 0);
  const listCount = LIST.reduce((s, g) => s + g.items.length, 0);

  useEffect(() => { if (scrollRef.current) scrollRef.current.scrollTop = scrollRef.current.scrollHeight; }, [msgs, typing]);

  const send = (textRaw) => {
    const text = (textRaw ?? input).trim();
    if (!text) return;
    const uid = Date.now();
    setMsgs(m => [...m, { id: uid, who: 'user', text }]);
    setInput('');
    setTyping(true);
    const isRecipe = /soup|minestrone|cook|dinner|recipe|make|meal/i.test(text);
    setTimeout(() => {
      setTyping(false);
      if (isRecipe) {
        setMsgs(m => [...m,
          { id: uid + 1, who: 'sage', text: "Great choice! Minestrone needs 11 ingredients. I checked prices across your 5 stores — here's the cheapest split:" },
          { id: uid + 2, who: 'recipe' },
        ]);
      } else {
        setMsgs(m => [...m, { id: uid + 1, who: 'sage', text: "I can help with that! Try asking me to plan a specific meal — e.g. \u201Ccook a Thai green curry\u201D — and I'll price every ingredient and build your list." }]);
      }
    }, 1100);
  };

  return (
    <div style={{ position: 'absolute', inset: 0, background: t.bg, display: 'flex', flexDirection: 'column' }}>
      {/* header */}
      <div style={{ ...glass(t), paddingTop: 54, paddingBottom: 12, display: 'flex', alignItems: 'center', gap: 11, padding: '54px 18px 12px', zIndex: 5, boxShadow: t.shadowSoft }}>
        <SageAvatar size={38} />
        <div style={{ flex: 1 }}>
          <div style={{ fontSize: 17, fontWeight: 750, color: t.label }}>Sage</div>
          <div style={{ fontSize: 12, color: t.accent, fontWeight: 600, display: 'flex', alignItems: 'center', gap: 4 }}><span style={{ width: 6, height: 6, borderRadius: 3, background: t.accent, display: 'inline-block' }} /> AI grocery assistant</div>
        </div>
        <Icon name="sliders" size={22} color={t.secondary} />
      </div>

      {/* messages */}
      <div ref={scrollRef} style={{ flex: 1, overflowY: 'auto', padding: '16px 16px 8px', display: 'flex', flexDirection: 'column', gap: 12 }}>
        {msgs.map(m => {
          if (m.who === 'recipe') return <RecipeCard key={m.id} t={t} total={listTotal} count={listCount} onAdd={onBuildList} />;
          const me = m.who === 'user';
          return (
            <div key={m.id} style={{ display: 'flex', gap: 8, alignSelf: me ? 'flex-end' : 'flex-start', maxWidth: '82%', alignItems: 'flex-end' }}>
              {!me && <SageAvatar size={28} />}
              <div style={{
                background: me ? `linear-gradient(160deg,${t.accent},${t.accentDeep})` : t.card,
                color: me ? '#fff' : t.label, padding: '11px 14px', fontSize: 15, lineHeight: 1.42,
                borderRadius: me ? '18px 18px 5px 18px' : '18px 18px 18px 5px',
                boxShadow: me ? `0 4px 12px ${t.accent}33` : t.shadowSoft,
              }}>{m.text}</div>
            </div>
          );
        })}
        {typing && (
          <div style={{ display: 'flex', gap: 8, alignItems: 'flex-end' }}>
            <SageAvatar size={28} />
            <div style={{ background: t.card, padding: '14px 16px', borderRadius: '18px 18px 18px 5px', display: 'flex', gap: 5, boxShadow: t.shadowSoft }}>
              {[0,1,2].map(i => <div key={i} style={{ width: 7, height: 7, borderRadius: 4, background: t.tertiary, animation: `gsBlink 1s ${i*0.18}s infinite` }} />)}
            </div>
          </div>
        )}
      </div>

      {/* suggestion chips */}
      {msgs.length <= 2 && !typing && (
        <div style={{ display: 'flex', gap: 8, overflowX: 'auto', padding: '4px 16px 10px', scrollbarWidth: 'none' }}>
          {chips.map(c => (
            <button key={c} onClick={() => send(c.replace(/^\S+\s/, ''))} style={{ flexShrink: 0, border: `1px solid ${t.separator}`, background: t.card, color: t.label, borderRadius: 16, padding: '8px 13px', fontSize: 13.5, fontWeight: 550, cursor: 'pointer', fontFamily: SF }}>{c}</button>
          ))}
        </div>
      )}

      {/* input bar */}
      <div style={{ padding: '8px 14px', paddingBottom: focused ? 8 : 90, background: t.bg, display: 'flex', alignItems: 'center', gap: 9, zIndex: focused ? 135 : 5, position: 'relative' }}>
        <div style={{ flex: 1, display: 'flex', alignItems: 'center', gap: 8, background: t.fill, borderRadius: 21, padding: '5px 6px 5px 16px' }}>
          <input value={input} onChange={e => setInput(e.target.value)} onFocus={() => setFocused(true)} onBlur={() => setTimeout(() => setFocused(false), 120)}
            onKeyDown={e => { if (e.key === 'Enter') send(); }}
            placeholder="Message Sage…" style={{ flex: 1, border: 'none', background: 'transparent', outline: 'none', fontSize: 16, color: t.label, fontFamily: SF, padding: '8px 0' }} />
          <button onClick={() => send()} disabled={!input.trim()} style={{ width: 34, height: 34, borderRadius: 17, border: 'none', background: input.trim() ? `linear-gradient(160deg,${t.accent},${t.accentDeep})` : t.quaternary, display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: input.trim() ? 'pointer' : 'default', flexShrink: 0 }}>
            <Icon name="send" size={18} color="#fff" fill />
          </button>
        </div>
      </div>

      {focused && <div style={{ position: 'absolute', left: 0, right: 0, bottom: 0, zIndex: 130 }}><IOSKeyboard dark={t.mode === 'dark'} /></div>}
    </div>
  );
}

function RecipeCard({ t, total, count, onAdd }) {
  const [added, setAdded] = useState(false);
  return (
    <div style={{ alignSelf: 'flex-start', maxWidth: '90%', marginLeft: 36 }}>
      <Card t={t} pad={0} style={{ overflow: 'hidden', width: 280 }}>
        {/* header */}
        <div style={{ padding: 15, background: t.accentSoft }}>
          <div style={{ fontSize: 16.5, fontWeight: 800, color: t.label }}>Minestrone soup 🍲</div>
          <div style={{ fontSize: 12.5, color: t.secondary, marginTop: 2 }}>Serves 4 · ~35 min</div>
          <div style={{ display: 'flex', gap: 14, marginTop: 12 }}>
            <div><div style={{ fontSize: 11, color: t.secondary }}>Ingredients</div><div style={{ fontSize: 16, fontWeight: 800, color: t.label, fontFamily: MONO }}>{count}</div></div>
            <div><div style={{ fontSize: 11, color: t.secondary }}>Stores</div><div style={{ fontSize: 16, fontWeight: 800, color: t.label, fontFamily: MONO }}>{LIST.length}</div></div>
            <div><div style={{ fontSize: 11, color: t.secondary }}>Cheapest total</div><div style={{ fontSize: 16, fontWeight: 800, color: t.accent, fontFamily: MONO }}>{money(total)}</div></div>
          </div>
        </div>
        {/* store split preview */}
        <div style={{ padding: '12px 15px' }}>
          {LIST.map((g, k) => {
            const sub = g.items.reduce((a, i) => a + i.price, 0);
            return (
              <div key={k} style={{ display: 'flex', alignItems: 'center', gap: 10, marginBottom: k < LIST.length - 1 ? 10 : 0 }}>
                <StoreBadge store={g.store} size={28} radius={8} t={t} />
                <div style={{ flex: 1 }}>
                  <div style={{ fontSize: 13.5, fontWeight: 650, color: t.label }}>{STORES[g.store].name}</div>
                  <div style={{ fontSize: 11.5, color: t.secondary }}>{g.items.length} items · cheapest here</div>
                </div>
                <span style={{ fontSize: 13.5, fontWeight: 750, color: t.label, fontFamily: MONO }}>{money(sub)}</span>
              </div>
            );
          })}
          <div style={{ fontSize: 12, color: t.secondary, marginTop: 12, background: t.fill, padding: '8px 10px', borderRadius: 9 }}>💡 Buying all at one store would cost <b style={{ color: t.down }}>$24.80</b> — splitting saves <b style={{ color: t.accent }}>$3.40</b>.</div>
        </div>
        <div style={{ padding: '0 15px 15px' }}>
          <Button t={t} full size="sm" variant={added ? 'soft' : 'primary'} icon={added ? 'check' : 'cart'} onClick={() => { setAdded(true); onAdd(); }}>
            {added ? 'Added to list' : `Add ${count} items to list`}
          </Button>
        </div>
      </Card>
    </div>
  );
}

Object.assign(window, { Sage, SageAvatar });
