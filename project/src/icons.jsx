// icons.jsx — minimal SF-style line/solid icons. 24x24 grid, stroke-based.

function Icon({ name, size = 22, color = 'currentColor', stroke = 2, fill = false, style = {} }) {
  const common = {
    width: size, height: size, viewBox: '0 0 24 24', fill: 'none',
    stroke: color, strokeWidth: stroke, strokeLinecap: 'round', strokeLinejoin: 'round',
    style: { display: 'block', ...style },
  };
  const solid = { width: size, height: size, viewBox: '0 0 24 24', fill: color, stroke: 'none', style: { display: 'block', ...style } };

  switch (name) {
    case 'house': return fill
      ? <svg {...solid}><path d="M12 3.2 3.5 10v9.3c0 .8.6 1.4 1.4 1.4H9v-6h6v6h4.1c.8 0 1.4-.6 1.4-1.4V10L12 3.2Z"/></svg>
      : <svg {...common}><path d="M3.5 10 12 3.5 20.5 10v9.3c0 .7-.6 1.2-1.2 1.2H4.7c-.6 0-1.2-.5-1.2-1.2V10Z"/><path d="M9.2 20.5v-6.2h5.6v6.2"/></svg>;
    case 'chart': return fill
      ? <svg {...solid}><rect x="3.5" y="12" width="4" height="8.5" rx="1.3"/><rect x="10" y="7" width="4" height="13.5" rx="1.3"/><rect x="16.5" y="3.5" width="4" height="17" rx="1.3"/></svg>
      : <svg {...common}><rect x="3.5" y="12" width="4" height="8.5" rx="1.3"/><rect x="10" y="7" width="4" height="13.5" rx="1.3"/><rect x="16.5" y="3.5" width="4" height="17" rx="1.3"/></svg>;
    case 'camera': return <svg {...common}><path d="M3 8.5c0-1 .8-1.8 1.8-1.8h2.1l1-1.7c.2-.4.6-.6 1-.6h4.2c.4 0 .8.2 1 .6l1 1.7h2.1c1 0 1.8.8 1.8 1.8v8.7c0 1-.8 1.8-1.8 1.8H4.8c-1 0-1.8-.8-1.8-1.8V8.5Z"/><circle cx="12" cy="12.6" r="3.4"/></svg>;
    case 'sparkles': return <svg {...common}><path d="M12 3.5 13.4 9 19 10.4 13.4 11.8 12 17.4 10.6 11.8 5 10.4 10.6 9 12 3.5Z"/><path d="M18.5 15.5l.6 2 2 .6-2 .6-.6 2-.6-2-2-.6 2-.6.6-2Z"/></svg>;
    case 'chat': return fill
      ? <svg {...solid}><path d="M4 5.5h16c.8 0 1.5.7 1.5 1.5v8c0 .8-.7 1.5-1.5 1.5H9.5L5 20v-3.5H4c-.8 0-1.5-.7-1.5-1.5V7c0-.8.7-1.5 1.5-1.5Z"/></svg>
      : <svg {...common}><path d="M4 5.5h16c.8 0 1.5.7 1.5 1.5v8c0 .8-.7 1.5-1.5 1.5H9.5L5 20v-3.5H4c-.8 0-1.5-.7-1.5-1.5V7c0-.8.7-1.5 1.5-1.5Z"/></svg>;
    case 'list': return <svg {...common}><path d="M8 6.5h12M8 12h12M8 17.5h12"/><circle cx="4" cy="6.5" r="1.2" fill={color}/><circle cx="4" cy="12" r="1.2" fill={color}/><circle cx="4" cy="17.5" r="1.2" fill={color}/></svg>;
    case 'cart': return <svg {...common}><path d="M3 4.5h2.2l2 11c.1.6.6 1 1.2 1h8.4c.6 0 1.1-.4 1.2-1l1.5-7.5H6"/><circle cx="9" cy="20" r="1.3"/><circle cx="17" cy="20" r="1.3"/></svg>;
    case 'plus': return <svg {...common}><path d="M12 5v14M5 12h14"/></svg>;
    case 'check': return <svg {...common}><path d="M5 12.5 10 17.5 19.5 7"/></svg>;
    case 'check-circle': return fill
      ? <svg {...solid}><circle cx="12" cy="12" r="9.2"/><path d="M8 12.4 11 15.4 16.2 9" stroke="#fff" strokeWidth="2" fill="none" strokeLinecap="round" strokeLinejoin="round"/></svg>
      : <svg {...common}><circle cx="12" cy="12" r="9"/><path d="M8 12.4 11 15.4 16 9"/></svg>;
    case 'chevron-right': return <svg {...common}><path d="M9 5l7 7-7 7"/></svg>;
    case 'chevron-left': return <svg {...common}><path d="M15 5l-7 7 7 7"/></svg>;
    case 'chevron-down': return <svg {...common}><path d="M5 9l7 7 7-7"/></svg>;
    case 'x': return <svg {...common}><path d="M6 6l12 12M18 6 6 18"/></svg>;
    case 'search': return <svg {...common}><circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5"/></svg>;
    case 'location': return <svg {...common}><path d="M12 21c4.5-4.3 6.8-7.8 6.8-10.8A6.8 6.8 0 0 0 5.2 10.2C5.2 13.2 7.5 16.7 12 21Z"/><circle cx="12" cy="10.2" r="2.4"/></svg>;
    case 'calendar': return <svg {...common}><rect x="3.5" y="5" width="17" height="15.5" rx="2.5"/><path d="M3.5 9.5h17M8 3v3.5M16 3v3.5"/></svg>;
    case 'flame': return fill
      ? <svg {...solid}><path d="M12 2.5c.4 3-1.5 4.4-2.9 6-1.5 1.7-2.6 3.2-2.6 5.6A5.5 5.5 0 0 0 17.5 14c0-2.2-1-3.7-1.8-4.7-.4 1-1.2 1.6-2 1.8.8-2.6-.2-6-1.7-8.6Z"/></svg>
      : <svg {...common}><path d="M12 2.5c.4 3-1.5 4.4-2.9 6-1.5 1.7-2.6 3.2-2.6 5.6A5.5 5.5 0 0 0 17.5 14c0-2.2-1-3.7-1.8-4.7-.4 1-1.2 1.6-2 1.8.8-2.6-.2-6-1.7-8.6Z"/></svg>;
    case 'arrow-down': return <svg {...common}><path d="M12 5v14M6 13l6 6 6-6"/></svg>;
    case 'arrow-up': return <svg {...common}><path d="M12 19V5M6 11l6-6 6 6"/></svg>;
    case 'trend-down': return <svg {...common}><path d="M3.5 6.5 10 13l3.5-3.5L20.5 16.5"/><path d="M20.5 11.5v5h-5"/></svg>;
    case 'photo': return <svg {...common}><rect x="3.5" y="5" width="17" height="14" rx="2.5"/><circle cx="8.5" cy="9.5" r="1.6"/><path d="M5 17l4.5-4.5 3 3 3.5-3.5 4 4"/></svg>;
    case 'photo-stack': return <svg {...common}><rect x="6" y="3.5" width="14.5" height="11.5" rx="2.2"/><path d="M16.5 18.5H6c-1.4 0-2.5-1.1-2.5-2.5V7"/><circle cx="10.5" cy="7.5" r="1.3"/><path d="M7 12l3-3 2.5 2.5 3-3 4.5 4.5"/></svg>;
    case 'bolt': return fill
      ? <svg {...solid}><path d="M13 2 4.5 13.2H11l-1 8.8L19.5 10H13l0-8Z"/></svg>
      : <svg {...common}><path d="M13 2.5 5 13h6l-1 8.5L19 10.5h-6l0-8Z"/></svg>;
    case 'gear': return <svg {...common}><circle cx="12" cy="12" r="3.2"/><path d="M12 2.5v3M12 18.5v3M21.5 12h-3M5.5 12h-3M18.7 5.3l-2.1 2.1M7.4 16.6l-2.1 2.1M18.7 18.7l-2.1-2.1M7.4 7.4 5.3 5.3"/></svg>;
    case 'pencil': return <svg {...common}><path d="M16.5 4.5l3 3L8 19l-4 1 1-4L16.5 4.5Z"/></svg>;
    case 'trash': return <svg {...common}><path d="M4.5 6.5h15M9 6.5V4.8c0-.7.6-1.3 1.3-1.3h3.4c.7 0 1.3.6 1.3 1.3v1.7M6.5 6.5l.9 12.7c.1.9.8 1.6 1.7 1.6h5.8c.9 0 1.6-.7 1.7-1.6l.9-12.7"/></svg>;
    case 'warning': return <svg {...common}><path d="M12 3.5 21.5 20H2.5L12 3.5Z"/><path d="M12 10v4.5M12 17.5v.1"/></svg>;
    case 'leaf': return <svg {...common}><path d="M5 19c-1-9 5.5-14 15-14 .5 8-4.5 14.5-13 14-.7-3 1-7 6-9"/></svg>;
    case 'sun': return <svg {...common}><circle cx="12" cy="12" r="4"/><path d="M12 2v2.5M12 19.5V22M22 12h-2.5M4.5 12H2M18.7 5.3l-1.8 1.8M7.1 16.9l-1.8 1.8M18.7 18.7l-1.8-1.8M7.1 7.1 5.3 5.3"/></svg>;
    case 'moon': return <svg {...common}><path d="M20 13.5A8 8 0 0 1 10.5 4 8 8 0 1 0 20 13.5Z"/></svg>;
    case 'lock': return fill
      ? <svg {...solid}><rect x="4.5" y="10.5" width="15" height="10" rx="2.6"/><path d="M7.5 10.5V8a4.5 4.5 0 0 1 9 0v2.5" fill="none" stroke={color} strokeWidth="2"/></svg>
      : <svg {...common}><rect x="4.5" y="10.5" width="15" height="10" rx="2.6"/><path d="M7.5 10.5V8a4.5 4.5 0 0 1 9 0v2.5"/></svg>;
    case 'crown': return fill
      ? <svg {...solid}><path d="M3 7.5 6.8 11 12 4.5 17.2 11 21 7.5 19.5 18.5c-.1.6-.6 1-1.2 1H5.7c-.6 0-1.1-.4-1.2-1L3 7.5Z"/></svg>
      : <svg {...common}><path d="M3 7.5 7 11l5-6.5L17 11l4-3.5-1.5 11c-.1.6-.6 1-1.2 1H5.7c-.6 0-1.1-.4-1.2-1L3 7.5Z"/></svg>;
    case 'receipt': return <svg {...common}><path d="M6 3.5h12v17l-2-1.3-2 1.3-2-1.3-2 1.3-2-1.3-2 1.3V3.5Z"/><path d="M9 8h6M9 11.5h6M9 15h3"/></svg>;
    case 'sliders': return <svg {...common}><path d="M4 7h10M18 7h2M4 17h2M10 17h10"/><circle cx="16" cy="7" r="2.2"/><circle cx="8" cy="17" r="2.2"/></svg>;
    case 'route': return <svg {...common}><circle cx="6" cy="6" r="2.3"/><circle cx="18" cy="18" r="2.3"/><path d="M6 8.3v4.2c0 2.2 1.8 4 4 4h4.5"/><path d="M8.3 6H13c2.2 0 4 1.8 4 4v3.5"/></svg>;
    case 'star': return fill
      ? <svg {...solid}><path d="M12 3 14.6 8.6 20.5 9.3 16 13.4 17.2 19.5 12 16.4 6.8 19.5 8 13.4 3.5 9.3 9.4 8.6 12 3Z"/></svg>
      : <svg {...common}><path d="M12 3.5 14.5 9l5.5.6-4.2 3.8 1.2 5.6L12 16.3 7 19l1.2-5.6L4 9.6 9.5 9 12 3.5Z"/></svg>;
    case 'clock': return <svg {...common}><circle cx="12" cy="12" r="8.5"/><path d="M12 7v5.2l3.3 2"/></svg>;
    case 'tag': return <svg {...common}><path d="M3.5 11.2V5a1.5 1.5 0 0 1 1.5-1.5h6.2c.4 0 .8.2 1 .4l8 8a1.5 1.5 0 0 1 0 2.1l-5.7 5.7a1.5 1.5 0 0 1-2.1 0l-8-8c-.3-.3-.4-.6-.4-1Z"/><circle cx="7.8" cy="7.8" r="1.2" fill={color}/></svg>;
    case 'scan-frame': return <svg {...common}><path d="M3.5 8V5.5c0-1.1.9-2 2-2H8M16 3.5h2.5c1.1 0 2 .9 2 2V8M20.5 16v2.5c0 1.1-.9 2-2 2H16M8 20.5H5.5c-1.1 0-2-.9-2-2V16"/></svg>;
    case 'arrow-right': return <svg {...common}><path d="M5 12h14M13 6l6 6-6 6"/></svg>;
    case 'send': return fill
      ? <svg {...solid}><path d="M4 11.5 19.5 12 4 12.5 6 18l13.5-6L6 6 4 11.5Z"/></svg>
      : <svg {...common}><path d="M4.5 11.5 19 12 4.5 12.5 6.2 18 19 12 6.2 6 4.5 11.5Z"/></svg>;
    case 'flash': return <svg {...common}><path d="M13 2.5 5 13h6l-1 8.5L19 10.5h-6l0-8Z"/></svg>;
    case 'info': return <svg {...common}><circle cx="12" cy="12" r="8.5"/><path d="M12 11v5M12 8v.1"/></svg>;
    case 'shield': return <svg {...common}><path d="M12 3 19 5.5v5c0 4.6-3 8.2-7 10-4-1.8-7-5.4-7-10v-5L12 3Z"/><path d="M9 12l2 2 4-4"/></svg>;
    default: return <svg {...common}><circle cx="12" cy="12" r="8"/></svg>;
  }
}

Object.assign(window, { Icon });
