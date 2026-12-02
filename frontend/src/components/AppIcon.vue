<script setup lang="ts">
import { computed } from 'vue'

export type IconName =
  | 'activity' | 'clock' | 'comment' | 'compass' | 'edit' | 'eye'
  | 'heart' | 'heart-filled' | 'play' | 'plus' | 'search' | 'share'
  | 'star' | 'star-filled' | 'trash' | 'upload' | 'user' | 'users' | 'video'

const props = withDefaults(defineProps<{ name: IconName; size?: number | string }>(), { size: 18 })

const icons: Record<IconName, { paths: string[]; filled?: boolean }> = {
  activity: { paths: ['M3 12h4l3-8 4 16 3-8h4'] },
  clock: { paths: ['M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18Z', 'M12 7v5l3 3'] },
  comment: { paths: ['M20 12a8 8 0 0 1-8 8H4l2-3a8 8 0 1 1 14-5Z'] },
  compass: { paths: ['M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18Z', 'm15.5 8.5-2 5-5 2 2-5 5-2Z'] },
  edit: { paths: ['M12 20h9', 'M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4L16.5 3.5Z'] },
  eye: { paths: ['M2.5 12s3.5-7 9.5-7 9.5 7 9.5 7-3.5 7-9.5 7-9.5-7-9.5-7Z', 'M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6Z'] },
  heart: { paths: ['M12 20.5C7 16.5 3 13.3 3 9.2 3 6.4 5.1 4.5 7.7 4.5c1.7 0 3.3.9 4.3 2.3a5.3 5.3 0 0 1 4.3-2.3c2.6 0 4.7 1.9 4.7 4.7 0 4.1-4 7.3-9 11.3Z'] },
  'heart-filled': { paths: ['M12 20.5C7 16.5 3 13.3 3 9.2 3 6.4 5.1 4.5 7.7 4.5c1.7 0 3.3.9 4.3 2.3a5.3 5.3 0 0 1 4.3-2.3c2.6 0 4.7 1.9 4.7 4.7 0 4.1-4 7.3-9 11.3Z'], filled: true },
  play: { paths: ['M8 5.8v12.4c0 .8.9 1.3 1.6.9l9.6-6.2c.7-.4.7-1.4 0-1.8L9.6 4.9C8.9 4.5 8 5 8 5.8Z'], filled: true },
  plus: { paths: ['M12 5v14M5 12h14'] },
  search: { paths: ['M10.5 18a7.5 7.5 0 1 0 0-15 7.5 7.5 0 0 0 0 15ZM16 16l5 5'] },
  share: { paths: ['M14 6l7 6-7 6v-4C8 14 5 16 3 20c0-7 4-10 11-10V6Z'] },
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
      stroke-width="1.8"
      stroke-linecap="round"
      stroke-linejoin="round" />
  </svg>
</template>
