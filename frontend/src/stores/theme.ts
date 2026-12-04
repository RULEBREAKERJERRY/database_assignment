import { defineStore } from 'pinia'
import { ref } from 'vue'

export const themes = [
  { id: 'light', label: '浅色', colorScheme: 'light', icon: 'sun' },
  { id: 'dark', label: '深色', colorScheme: 'dark', icon: 'moon' }
] as const

const storageKey = 'tubili.theme'
const legacyStorageKey = 'lightstream.theme'
type Theme = (typeof themes)[number]

function readTheme(): Theme {
  try {
    const saved = localStorage.getItem(storageKey) ?? localStorage.getItem(legacyStorageKey)
    return themes.find(theme => theme.id === saved) ?? themes[0]
  } catch {
    return themes[0]
  }
}

function applyTheme(theme: Theme) {
  const root = document.documentElement
  root.dataset.theme = theme.id
  root.classList.toggle('dark', theme.colorScheme === 'dark')
  root.style.colorScheme = theme.colorScheme
}

export const useThemeStore = defineStore('theme', () => {
  const initial = readTheme()
  const selected = ref(initial.id)
  applyTheme(initial)

  function select(id: string) {
    const theme = themes.find(option => option.id === id)
    if (!theme) return

    selected.value = theme.id
    applyTheme(theme)
    try {
      localStorage.setItem(storageKey, theme.id)
    } catch {
      // The current page can still switch themes when storage is unavailable.
    }
  }

  return { selected, select }
})
