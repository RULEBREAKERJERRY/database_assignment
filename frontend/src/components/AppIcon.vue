<script setup lang="ts">
import { computed } from 'vue'

export type IconName =
  | 'activity' | 'arrow-right' | 'chart' | 'check' | 'clock' | 'close' | 'comment' | 'compass'
  | 'edit' | 'eye' | 'eye-off' | 'filter' | 'flame' | 'grid' | 'heart' | 'heart-filled'
  | 'list' | 'lock' | 'logout' | 'network' | 'play' | 'plus' | 'refresh' | 'search' | 'share'
  | 'shield' | 'sidebar' | 'sparkles' | 'star' | 'star-filled' | 'trash'
  | 'upload' | 'user' | 'users' | 'video'
  | 'monitor' | 'moon' | 'shirt' | 'sun'

const props = withDefaults(defineProps<{ name: IconName; size?: number | string }>(), { size: 18 })

const icons: Record<IconName, { paths: string[]; filled?: boolean }> = {
  monitor: { paths: ['M3 5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V5Z', 'M8 21h8', 'M12 17v4'] },
  moon: { paths: ['M20.9 13.3A9 9 0 0 1 10.7 3.1 9 9 0 1 0 20.9 13.3Z'] },
  shirt: { paths: ['M8 4 3 6.5 2 11l4 1.5V20h12v-7.5l4-1.5-1-4.5L16 4a4 4 0 0 1-8 0Z'] },
  sun: { paths: ['M16 12a4 4 0 1 1-8 0 4 4 0 0 1 8 0Z', 'M12 2v2m0 16v2M2 12h2m16 0h2M4.9 4.9l1.4 1.4m11.4 11.4 1.4 1.4m0-14.2-1.4 1.4M6.3 17.7l-1.4 1.4'] },
  activity: { paths: ['M3 12h4l3-8 4 16 3-8h4'] },
  'arrow-right': { paths: ['M5 12h14', 'm13 6 6 6-6 6'] },
  chart: { paths: ['M4 19h16', 'M7 15V9', 'M12 15V5', 'M17 15v-3'] },
  check: { paths: ['m5 12 5 5L20 7'] },
  clock: { paths: ['M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18Z', 'M12 7v5l3 3'] },
  close: { paths: ['M18 6 6 18', 'm6 6 12 12'] },
  comment: { paths: ['M20 12a8 8 0 0 1-8 8H4l2-3a8 8 0 1 1 14-5Z'] },
  compass: { paths: ['M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18Z', 'm15.5 8.5-2 5-5 2 2-5 5-2Z'] },
  edit: { paths: ['M12 20h9', 'M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5Z'] },
  eye: { paths: ['M2.5 12s3.5-7 9.5-7 9.5 7 9.5 7-3.5 7-9.5 7-9.5-7-9.5-7Z', 'M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6Z'] },
  'eye-off': { paths: ['M4 10c2.2 3.2 5 4.8 8 4.8s5.8-1.6 8-4.8', 'm6.5 12.8-1.5 2.4', 'M12 14.8v2.7', 'm17.5 12.8 1.5 2.4'] },
  filter: { paths: ['M4 5h16l-6.2 7.3v5.2l-3.6 1.8v-7L4 5Z'] },
  flame: { paths: ['M12 3c1.5 3.2 5 5.2 5 9.5a5 5 0 0 1-10 0c0-2 1-3.8 2.4-5.2-.2 1.6.8 2.6 2 2.7-.4-2.3.1-4.8.6-7Z'] },
  grid: { paths: ['M4 4h7v7H4V4Z', 'M13 4h7v7h-7V4Z', 'M4 13h7v7H4v-7Z', 'M13 13h7v7h-7v-7Z'] },
  heart: { paths: ['M12 20.5C7 16.5 3 13.3 3 9.2 3 6.4 5.1 4.5 7.7 4.5c1.7 0 3.3.9 4.3 2.3a5.3 5.3 0 0 1 4.3-2.3c2.6 0 4.7 1.9 4.7 4.7 0 4.1-4 7.3-9 11.3Z'] },
  'heart-filled': { paths: ['M12 20.5C7 16.5 3 13.3 3 9.2 3 6.4 5.1 4.5 7.7 4.5c1.7 0 3.3.9 4.3 2.3a5.3 5.3 0 0 1 4.3-2.3c2.6 0 4.7 1.9 4.7 4.7 0 4.1-4 7.3-9 11.3Z'], filled: true },
  list: { paths: ['M8 6h13', 'M8 12h13', 'M8 18h13', 'M3.5 6h.5', 'M3.5 12h.5', 'M3.5 18h.5'] },
  lock: { paths: ['M6 11h12a2 2 0 0 1 2 2v6a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2v-6a2 2 0 0 1 2-2Z', 'M8 11V7a4 4 0 0 1 8 0v4'] },
  logout: { paths: ['M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4', 'm16 17 5-5-5-5', 'M21 12H9'] },
  network: { paths: ['M6 6a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5Z', 'M18 8a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5Z', 'M12 22a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5Z', 'm8 5 7.5 1.5', 'm7 6 4 11', 'm17 8-4 9'] },
  play: { paths: ['M8 5.8v12.4c0 .8.9 1.3 1.6.9l9.6-6.2c.7-.4.7-1.4 0-1.8L9.6 4.9C8.9 4.5 8 5 8 5.8Z'], filled: true },
  plus: { paths: ['M12 5v14M5 12h14'] },
  refresh: { paths: ['M20 11a8 8 0 0 0-14.6-4.5M4 4v4h4', 'M4 13a8 8 0 0 0 14.6 4.5M20 20v-4h-4'] },
  search: { paths: ['M10.5 18a7.5 7.5 0 1 0 0-15 7.5 7.5 0 0 0 0 15ZM16 16l5 5'] },
  share: { paths: ['M14 6l7 6-7 6v-4C8 14 5 16 3 20c0-7 4-10 11-10V6Z'] },
  shield: { paths: ['M12 3 4 6.5v5.3c0 5 3.4 8.6 8 10.2 4.6-1.6 8-5.2 8-10.2V6.5L12 3Z', 'm9 12 2 2 4-4'] },
  sidebar: { paths: ['M4 5a2 2 0 0 1 2-2h12a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V5Z', 'M9 3v18'] },
  sparkles: { paths: ['m12 3 1.9 4.6L18.5 9l-4.6 1.9L12 15.5l-1.9-4.6L5.5 9l4.6-1.4L12 3Z', 'm19 15 .9 2.1 2.1.9-2.1.9-.9 2.1-.9-2.1-2.1-.9 2.1-.9.9-2.1Z'] },
  star: { paths: ['m12 3 2.8 5.6 6.2.9-4.5 4.4 1.1 6.1L12 17l-5.6 3 1.1-6.1L3 9.5l6.2-.9L12 3Z'] },
  'star-filled': { paths: ['m12 3 2.8 5.6 6.2.9-4.5 4.4 1.1 6.1L12 17l-5.6 3 1.1-6.1L3 9.5l6.2-.9L12 3Z'], filled: true },
  trash: { paths: ['M3 6h18', 'M8 6V4h8v2', 'M6 6l1 15h10l1-15', 'M10 11v6M14 11v6'] },
  upload: { paths: ['M12 16V4', 'm7 9 5-5 5 5', 'M4 20h16'] },
  user: { paths: ['M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8Z', 'M4 21a8 8 0 0 1 16 0'] },
  users: { paths: ['M9 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8Z', 'M2 21a7 7 0 0 1 14 0', 'M16 3.3a4 4 0 0 1 0 7.4', 'M17.5 14.5A7 7 0 0 1 22 21'] },
  video: { paths: ['M4 7a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v10a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V7Z', 'm17 10 4-2v8l-4-2'] }
}

const icon = computed(() => icons[props.name])
const boxSize = computed(() => typeof props.size === 'number' ? `${props.size}px` : props.size)
</script>

<template>
  <svg
    :width="boxSize"
    :height="boxSize"
    viewBox="0 0 24 24"
    fill="none"
    aria-hidden="true"
    focusable="false">
    <path
      v-for="path in icon.paths"
      :key="path"
      :d="path"
      :fill="icon.filled ? 'currentColor' : 'none'"
      :stroke="icon.filled ? 'none' : 'currentColor'"
      stroke-width="1.85"
      stroke-linecap="round"
      stroke-linejoin="round" />
  </svg>
</template>
