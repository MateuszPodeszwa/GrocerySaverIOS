// theme.jsx — design tokens, theme context, fonts, glass recipes
// Signature green tint, light + dark, "tasteful liquid glass"

const SF = '-apple-system, BlinkMacSystemFont, "SF Pro Text", "SF Pro Display", "Helvetica Neue", Helvetica, sans-serif';
const MONO = 'ui-monospace, "SF Mono", "SFMono-Regular", Menlo, monospace';

// Brand greens (shared chroma family)
const GREEN = '#15A85A';      // primary accent
const GREEN_DEEP = '#0C7C41'; // pressed / deep
const GREEN_BRIGHT = '#34C759'; // positive delta (Apple system green)
const RED = '#FF3B30';
const AMBER = '#FF9F0A';
const GOLD = '#E8B23A';

const lightTheme = {
  mode: 'light',
  font: SF, mono: MONO,
  accent: GREEN, accentDeep: GREEN_DEEP, up: GREEN_BRIGHT, down: RED, warn: AMBER, gold: GOLD,
  accentSoft: 'rgba(21,168,90,0.12)',
  accentText: GREEN_DEEP,
  bg: '#F2F2F6',
  bgGrad: 'linear-gradient(180deg,#EEF6F0 0%,#F2F2F6 38%)',
  card: '#FFFFFF',
  cardElevated: '#FFFFFF',
  fill: 'rgba(118,118,128,0.10)',     // input/segment fill
  fillStrong: 'rgba(118,118,128,0.16)',
  label: '#0C1116',
  secondary: 'rgba(60,60,67,0.6)',
  tertiary: 'rgba(60,60,67,0.32)',
  quaternary: 'rgba(60,60,67,0.16)',
  separator: 'rgba(60,60,67,0.13)',
  shadow: '0 1px 2px rgba(16,24,32,0.05), 0 8px 24px rgba(16,24,32,0.06)',
  shadowSoft: '0 1px 3px rgba(16,24,32,0.05)',
  // glass
  glassBg: 'rgba(255,255,255,0.72)',
  glassBorder: '0.5px solid rgba(255,255,255,0.7)',
  glassShine: 'inset 0 1px 0 rgba(255,255,255,0.9)',
  statusDark: false, // status bar uses dark glyphs
};

const darkTheme = {
  mode: 'dark',
  font: SF, mono: MONO,
  accent: '#2DD46F', accentDeep: '#1E9E52', up: '#34D058', down: '#FF453A', warn: '#FFD60A', gold: '#F2C661',
  accentSoft: 'rgba(45,212,111,0.16)',
  accentText: '#46E183',
  bg: '#000000',
  bgGrad: 'linear-gradient(180deg,#0B1A12 0%,#000000 42%)',
  card: '#1C1C1E',
  cardElevated: '#2C2C2E',
  fill: 'rgba(118,118,128,0.24)',
  fillStrong: 'rgba(118,118,128,0.36)',
  label: '#FFFFFF',
  secondary: 'rgba(235,235,245,0.62)',
  tertiary: 'rgba(235,235,245,0.34)',
  quaternary: 'rgba(235,235,245,0.18)',
  separator: 'rgba(84,84,88,0.55)',
  shadow: '0 1px 2px rgba(0,0,0,0.4), 0 10px 30px rgba(0,0,0,0.5)',
  shadowSoft: '0 1px 3px rgba(0,0,0,0.4)',
  glassBg: 'rgba(34,34,38,0.66)',
  glassBorder: '0.5px solid rgba(255,255,255,0.14)',
  glassShine: 'inset 0 1px 0 rgba(255,255,255,0.14)',
  statusDark: true,
};

const ThemeContext = React.createContext(lightTheme);
function useTheme() { return React.useContext(ThemeContext); }

// glass surface style helper
function glass(t, extra = {}) {
  return {
    background: t.glassBg,
    backdropFilter: 'blur(24px) saturate(180%)',
    WebkitBackdropFilter: 'blur(24px) saturate(180%)',
    border: t.glassBorder,
    boxShadow: t.glassShine,
    ...extra,
  };
}

Object.assign(window, { lightTheme, darkTheme, ThemeContext, useTheme, glass, SF, MONO,
  useState: React.useState, useEffect: React.useEffect, useRef: React.useRef, useMemo: React.useMemo });
