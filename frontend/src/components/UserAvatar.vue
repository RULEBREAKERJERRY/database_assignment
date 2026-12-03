<script setup lang="ts">
import { computed } from 'vue'

const props = withDefaults(defineProps<{ name?: string; size?: number }>(), { name: '?', size: 40 })

const palettes = [
  ['#fff0f3', '#e11d48', '#fecdd3'],
  ['#eff6ff', '#2563eb', '#bfdbfe'],
  ['#ecfdf5', '#059669', '#a7f3d0'],
  ['#f5f3ff', '#7c3aed', '#ddd6fe'],
  ['#fffbeb', '#d97706', '#fde68a'],
  ['#ecfeff', '#0891b2', '#a5f3fc']
]

const initial = computed(() => String(props.name || '?').trim().slice(0, 1).toUpperCase() || '?')

const palette = computed(() => {
  const str = String(props.name || '')
  let hash = 0
  for (let i = 0; i < str.length; i++) hash = (hash * 31 + str.charCodeAt(i)) >>> 0
  return palettes[hash % palettes.length]
})

const style = computed(() => ({
  width: `${props.size}px`,
  height: `${props.size}px`,
  fontSize: `${Math.max(12, Math.round(props.size * 0.4))}px`,
  '--avatar-bg': palette.value[0],
  '--avatar-text': palette.value[1],
  '--avatar-border': palette.value[2]
}))
</script>

<template>
  <span class="user-avatar" :style="style" aria-hidden="true">{{ initial }}</span>
</template>

<style scoped>
.user-avatar {
  display: inline-grid;
  flex: none;
  place-items: center;
  border-radius: 50%;
  font-weight: 700;
  line-height: 1;
  user-select: none;
  background: var(--avatar-bg);
  color: var(--avatar-text);
  box-shadow: inset 0 0 0 1px var(--avatar-border);
}

:global(html[data-theme='dark'] .user-avatar) {
  background: color-mix(in srgb, var(--avatar-text) 23%, var(--surface));
  color: color-mix(in srgb, var(--avatar-text) 30%, var(--text));
  box-shadow: inset 0 0 0 1px color-mix(in srgb, var(--avatar-text) 30%, var(--line));
}
</style>
