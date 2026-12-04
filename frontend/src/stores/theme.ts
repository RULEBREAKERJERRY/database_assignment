import { defineStore } from 'pinia'
import { computed, ref } from 'vue'

export type ThemeMode = 'light' | 'dark' | 'system'
export type ResolvedScheme = 'light' | 'dark'
export type BgStyle = 'tinted' | 'aurora' | 'pure'

export interface ThemeModeOption {
  id: ThemeMode
  label: string
  icon: 'sun' | 'moon' | 'monitor'
}

export interface PresetColorOption {
  id: string
  label: string
  hex: string
}

export interface BgStyleOption {
  id: BgStyle
  label: string
  desc: string
}

export const themeModes: ThemeModeOption[] = [
  { id: 'light', label: '浅色', icon: 'sun' },
  { id: 'dark', label: '深色', icon: 'moon' },
  { id: 'system', label: '系统', icon: 'monitor' }
]

export const presetColors: PresetColorOption[] = [
  { id: 'coral', label: '哔哩珊瑚粉', hex: '#fb5678' },
  { id: 'sky', label: '清风天青蓝', hex: '#00aeec' },
  { id: 'violet', label: '极光星云紫', hex: '#7c3aed' },
  { id: 'royal', label: '深海电光蓝', hex: '#2563eb' },
  { id: 'emerald', label: '森系翡翠绿', hex: '#10b981' },
  { id: 'amber', label: '落日琥珀橙', hex: '#f59e0b' }
]

export const bgStyles: BgStyleOption[] = [
  { id: 'tinted', label: '主题微染', desc: '底色与表面微融当前主题色相' },
  { id: 'aurora', label: '极光流光', desc: '叠加柔和双色弥散极光氛围' },
  { id: 'pure', label: '纯净中性', desc: '经典冷静中性灰阶底色' }
]

export const DEFAULT_MODE: ThemeMode = 'light'
export const DEFAULT_PRIMARY = '#fb5678'
export const DEFAULT_BG_STYLE: BgStyle = 'tinted'

const appearanceKey = 'tubili.appearance'
const legacyThemeKeys = ['tubili.theme', 'lightstream.theme']

interface StoredAppearance {
  mode: ThemeMode
  primaryColor: string
  bgStyle: BgStyle
}

interface HSL {
  h: number
  s: number
  l: number
}

const clamp = (val: number, min: number, max: number) => Math.min(max, Math.max(min, val))
const wrapHue = (h: number) => ((h % 360) + 360) % 360

export function normalizeHex(input: string): string {
  const clean = String(input || '').trim().toLowerCase()
  if (/^#[0-9a-f]{6}$/.test(clean)) return clean
  if (/^#[0-9a-f]{3}$/.test(clean)) {
    return `#${clean[1]}${clean[1]}${clean[2]}${clean[2]}${clean[3]}${clean[3]}`
  }
  return DEFAULT_PRIMARY
}

function hexToRgb(hex: string): [number, number, number] {
  const clean = normalizeHex(hex).slice(1)
  return [
    parseInt(clean.slice(0, 2), 16),
    parseInt(clean.slice(2, 4), 16),
    parseInt(clean.slice(4, 6), 16)
  ]
}

function rgbToHex(r: number, g: number, b: number): string {
  const toHex = (n: number) => clamp(Math.round(n), 0, 255).toString(16).padStart(2, '0')
  return `#${toHex(r)}${toHex(g)}${toHex(b)}`
}

function hexToHsl(hex: string): HSL {
  const [r255, g255, b255] = hexToRgb(hex)
  const r = r255 / 255
  const g = g255 / 255
  const b = b255 / 255
  const max = Math.max(r, g, b)
  const min = Math.min(r, g, b)
  const l = (max + min) / 2
  let h = 0
  let s = 0

  if (max !== min) {
    const d = max - min
    s = l > 0.5 ? d / (2 - max - min) : d / (max + min)
    switch (max) {
      case r:
        h = ((g - b) / d + (g < b ? 6 : 0)) * 60
        break
      case g:
        h = ((b - r) / d + 2) * 60
        break
      default:
        h = ((r - g) / d + 4) * 60
        break
    }
  }
  return { h: wrapHue(h), s: s * 100, l: l * 100 }
}

function hslToHex({ h, s, l }: HSL): string {
  const hue = wrapHue(h)
  const sat = clamp(s, 0, 100) / 100
  const light = clamp(l, 0, 100) / 100

  const c = (1 - Math.abs(2 * light - 1)) * sat
  const x = c * (1 - Math.abs(((hue / 60) % 2) - 1))
  const m = light - c / 2
  let r = 0
  let g = 0
  let b = 0

  if (hue < 60) [r, g, b] = [c, x, 0]
  else if (hue < 120) [r, g, b] = [x, c, 0]
  else if (hue < 180) [r, g, b] = [0, c, x]
  else if (hue < 240) [r, g, b] = [0, x, c]
  else if (hue < 300) [r, g, b] = [x, 0, c]
  else [r, g, b] = [c, 0, x]

  return rgbToHex((r + m) * 255, (g + m) * 255, (b + m) * 255)
}

function contrastOnColor(hex: string, scheme: ResolvedScheme): string {
  const [r, g, b] = hexToRgb(hex).map(v => {
    const c = v / 255
    return c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4)
  })
  const luminance = 0.2126 * r + 0.7152 * g + 0.0722 * b
  if (scheme === 'dark') return luminance >= 0.179 ? '#000000' : '#ffffff'
  return luminance > 0.46 ? '#0f172a' : '#ffffff'
}

/**
 * 根据种子色自动派生谐振副色（用于双色极光、图表副曲线、个人主页双光斑等）：
 * - 暖粉/红系 -> 清风天青蓝
 * - 青蓝系 -> 极光紫或珊瑚粉
 * - 其余色系 -> 黄金分割邻近对比色 (+148°)
 */
function deriveComplement(seedHsl: HSL, scheme: ResolvedScheme): string {
  const { h, s } = seedHsl
  let compHue = wrapHue(h + 148)
  let compSat = clamp(s, 68, 90)
  if (h >= 325 || h < 25) {
    compHue = 196
    compSat = 92
  } else if (h >= 175 && h <= 225) {
    compHue = 262
    compSat = 82
  }
  const compLight = scheme === 'dark' ? 62 : 48
  return hslToHex({ h: compHue, s: compSat, l: compLight })
}

export interface DerivedPalette {
  seed: string
  brand: string
  brandHover: string
  brandActive: string
  brandText: string
  brandAccent: string
  complement: string
  onBrand: string
  chartSeries: string[]
}

export function buildDerivedPalette(seedHex: string, scheme: ResolvedScheme): DerivedPalette {
  const seed = normalizeHex(seedHex)
  const hsl = hexToHsl(seed)

  const brand = scheme === 'light'
    ? hslToHex({ h: hsl.h, s: hsl.s, l: clamp(hsl.l, 36, 66) })
    : hslToHex({ h: hsl.h, s: Math.min(hsl.s, 52), l: clamp(hsl.l, 60, 68) })

  const brandHsl = hexToHsl(brand)

  const brandHover = scheme === 'light'
    ? hslToHex({ h: brandHsl.h, s: clamp(brandHsl.s + 4, 0, 100), l: clamp(brandHsl.l - 7, 24, 58) })
    : hslToHex({ h: brandHsl.h, s: clamp(brandHsl.s + 3, 0, 100), l: clamp(brandHsl.l + 6, 45, 78) })

  const brandActive = scheme === 'light'
    ? hslToHex({ h: brandHsl.h, s: clamp(brandHsl.s + 6, 0, 100), l: clamp(brandHsl.l - 13, 18, 52) })
    : hslToHex({ h: brandHsl.h, s: brandHsl.s, l: clamp(brandHsl.l - 6, 36, 66) })

  // 用于浅底胶囊/激活菜单上的高对比度品牌文字色
  const brandText = scheme === 'light'
    ? hslToHex({ h: brandHsl.h, s: clamp(brandHsl.s + 4, 0, 100), l: clamp(brandHsl.l - 10, 26, 46) })
    : hslToHex({ h: brandHsl.h, s: brandHsl.s, l: clamp(brandHsl.l + 12, 72, 80) })

  // 邻近偏移色（+16°），合成富有层次的品牌渐变
  const brandAccent = hslToHex({
    h: wrapHue(brandHsl.h + 16),
    s: scheme === 'dark' ? brandHsl.s : clamp(brandHsl.s + 4, 45, 96),
    l: clamp(brandHsl.l + 7, 44, 74)
  })

  const complement = deriveComplement(hsl, scheme)
  const onBrand = contrastOnColor(brand, scheme)

  // 8 分区环形图谐振色盘：首色跟随主题色，次色跟随谐振副色，其余均匀色相衍生
  const chartL = scheme === 'dark' ? 63 : 54
  const chartSeries = [
    brand,
    complement,
    hslToHex({ h: wrapHue(hsl.h + 42), s: 78, l: chartL }),
    hslToHex({ h: wrapHue(hsl.h + 96), s: 68, l: chartL - 4 }),
    hslToHex({ h: wrapHue(hsl.h + 198), s: 76, l: chartL }),
    hslToHex({ h: wrapHue(hsl.h + 250), s: 74, l: chartL + 2 }),
    hslToHex({ h: wrapHue(hsl.h + 305), s: 75, l: chartL }),
    scheme === 'dark' ? '#8998af' : '#64748b'
  ]

  return {
    seed,
    brand,
    brandHover,
    brandActive,
    brandText,
    brandAccent,
    complement,
    onBrand,
    chartSeries
  }
}

function readStoredAppearance(): StoredAppearance {
  try {
    const raw = localStorage.getItem(appearanceKey)
    if (raw) {
      const parsed = JSON.parse(raw)
      const mode: ThemeMode = ['light', 'dark', 'system'].includes(parsed?.mode) ? parsed.mode : DEFAULT_MODE
      const primaryColor = normalizeHex(parsed?.primaryColor || DEFAULT_PRIMARY)
      const bgStyle: BgStyle = ['tinted', 'aurora', 'pure'].includes(parsed?.bgStyle) ? parsed.bgStyle : DEFAULT_BG_STYLE
      return { mode, primaryColor, bgStyle }
    }
    for (const key of legacyThemeKeys) {
      const legacy = localStorage.getItem(key)
      if (legacy === 'dark' || legacy === 'light') {
        return { mode: legacy, primaryColor: DEFAULT_PRIMARY, bgStyle: DEFAULT_BG_STYLE }
      }
    }
  } catch {
    // Fallback to defaults when storage is unavailable.
  }
  return { mode: DEFAULT_MODE, primaryColor: DEFAULT_PRIMARY, bgStyle: DEFAULT_BG_STYLE }
}

function detectSystemScheme(): ResolvedScheme {
  if (typeof window !== 'undefined' && window.matchMedia?.('(prefers-color-scheme: dark)').matches) {
    return 'dark'
  }
  return 'light'
}

export const useThemeStore = defineStore('theme', () => {
  const initial = readStoredAppearance()
  const mode = ref<ThemeMode>(initial.mode)
  const primaryColor = ref<string>(initial.primaryColor)
  const bgStyle = ref<BgStyle>(initial.bgStyle)
  const systemScheme = ref<ResolvedScheme>(detectSystemScheme())

  if (typeof window !== 'undefined' && window.matchMedia) {
    const mq = window.matchMedia('(prefers-color-scheme: dark)')
    mq.addEventListener?.('change', event => {
      systemScheme.value = event.matches ? 'dark' : 'light'
      syncDomTokens()
    })
  }

  const resolvedScheme = computed<ResolvedScheme>(() =>
    mode.value === 'system' ? systemScheme.value : mode.value
  )

  const palette = computed<DerivedPalette>(() =>
    buildDerivedPalette(primaryColor.value, resolvedScheme.value)
  )

  const isCustomized = computed(() =>
    mode.value !== DEFAULT_MODE
    || primaryColor.value !== DEFAULT_PRIMARY
    || bgStyle.value !== DEFAULT_BG_STYLE
  )

  function persist() {
    try {
      localStorage.setItem(
        appearanceKey,
        JSON.stringify({
          mode: mode.value,
          primaryColor: primaryColor.value,
          bgStyle: bgStyle.value
        })
      )
    } catch {
      // Runtime appearance still works when storage is restricted.
    }
  }

  function syncDomTokens() {
    if (typeof document === 'undefined') return
    const root = document.documentElement
    const scheme = resolvedScheme.value
    const p = palette.value

    root.dataset.theme = scheme
    root.dataset.bg = bgStyle.value
    root.classList.toggle('dark', scheme === 'dark')
    root.style.colorScheme = scheme

    root.style.setProperty('--brand-seed', p.seed)
    root.style.setProperty('--brand', p.brand)
    root.style.setProperty('--brand-hover', p.brandHover)
    root.style.setProperty('--brand-active', p.brandActive)
    root.style.setProperty('--brand-deep', p.brandText)
    root.style.setProperty('--brand-accent', p.brandAccent)
    root.style.setProperty('--brand-complement', p.complement)
    root.style.setProperty('--on-brand', p.onBrand)
  }

  function setMode(next: ThemeMode) {
    mode.value = next
    syncDomTokens()
    persist()
  }

  function setPrimaryColor(hex: string) {
    primaryColor.value = normalizeHex(hex)
    syncDomTokens()
    persist()
  }

  function setBgStyle(next: BgStyle) {
    bgStyle.value = next
    syncDomTokens()
    persist()
  }

  function resetAppearance() {
    mode.value = DEFAULT_MODE
    primaryColor.value = DEFAULT_PRIMARY
    bgStyle.value = DEFAULT_BG_STYLE
    syncDomTokens()
    persist()
  }

  // Backward-compatible alias
  const selected = mode
  const select = (id: string) => {
    if (id === 'light' || id === 'dark' || id === 'system') setMode(id)
  }

  syncDomTokens()

  return {
    mode,
    selected,
    primaryColor,
    bgStyle,
    resolvedScheme,
    palette,
    isCustomized,
    setMode,
    select,
    setPrimaryColor,
    setBgStyle,
    resetAppearance
  }
})
