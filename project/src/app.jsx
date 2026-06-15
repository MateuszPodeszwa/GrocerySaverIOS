// app.jsx — root: theme, onboarding gate, tabs, overlays, navigation

function App() {
  const [mode, setMode] = useState(() => localStorage.getItem('gs_theme') || 'light');
  const t = mode === 'dark' ? darkTheme : lightTheme;
  const [onboarded, setOnboarded] = useState(() => localStorage.getItem('gs_onboarded') === '1');
  const [tab, setTab] = useState(() => localStorage.getItem('gs_tab') || 'home');
  const [seg, setSeg] = useState('compare');

  const [scanOpen, setScanOpen] = useState(false);
  const [paywallOpen, setPaywallOpen] = useState(false);
  const [compareProduct, setCompareProduct] = useState(null);
  const [receiptId, setReceiptId] = useState(null);
  const [listMsg, setListMsg] = useState(null);

  useEffect(() => { localStorage.setItem('gs_theme', mode); }, [mode]);
  useEffect(() => { localStorage.setItem('gs_tab', tab); }, [tab]);
  useEffect(() => { if (onboarded) localStorage.setItem('gs_onboarded', '1'); }, [onboarded]);

  const toggleTheme = () => setMode(m => (m === 'dark' ? 'light' : 'dark'));

  const nav = {
    tab: (id) => { setTab(id); setCompareProduct(null); setReceiptId(null); },
    compare: (p) => setCompareProduct(p),
    receipt: (id) => setReceiptId(id),
    paywall: () => setPaywallOpen(true),
  };

  const screen = () => {
    switch (tab) {
      case 'home': return <Home t={t} nav={nav} toggleTheme={toggleTheme} />;
      case 'insights': return <Insights t={t} nav={nav} seg={seg} setSeg={setSeg} />;
      case 'sage': return <Sage t={t} onBuildList={() => { setListMsg('Sage added your minestrone ingredients'); setTab('list'); }} />;
      case 'list': return <ShoppingList t={t} nav={nav} justAdded={listMsg} />;
      default: return <Home t={t} nav={nav} toggleTheme={toggleTheme} />;
    }
  };

  return (
    <ThemeContext.Provider value={t}>
      <div style={{ minHeight: '100vh', width: '100%', display: 'flex', alignItems: 'center', justifyContent: 'center', background: '#dfe2e6', padding: 20, boxSizing: 'border-box' }}>
        <Phone statusDark={mode === 'dark'}>
          {!onboarded ? (
            <Onboarding t={t} onDone={() => setOnboarded(true)} />
          ) : (
            <>
              <div style={{ position: 'absolute', inset: 0 }}>{screen()}</div>
              <TabBar t={t} tab={tab} onTab={(id) => { if (id !== 'list') setListMsg(null); nav.tab(id); }} onScan={() => setScanOpen(true)} />

              {receiptId && <ReceiptDetail t={t} id={receiptId} nav={nav} onClose={() => setReceiptId(null)} />}
              {compareProduct && <CompareDetail t={t} product={compareProduct} onClose={() => setCompareProduct(null)} onAddList={(p) => { setCompareProduct(null); setListMsg(`Added ${p} to your list`); setTab('list'); }} />}
              {scanOpen && <ScanFlow t={t} onClose={() => setScanOpen(false)} onSaved={(dest) => { setScanOpen(false); if (dest && dest !== 'home') nav.tab(dest); else setTab('home'); }} />}
              {paywallOpen && <Paywall t={t} onClose={() => setPaywallOpen(false)} />}
            </>
          )}
        </Phone>
      </div>
    </ThemeContext.Provider>
  );
}

ReactDOM.createRoot(document.getElementById('root')).render(<App />);
