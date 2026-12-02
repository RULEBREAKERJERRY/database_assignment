<script setup lang="ts">
import { computed } from 'vue'

const props = withDefaults(defineProps<{ name?: string; size?: number }>(), { name: '?', size: 40 })

const initial = computed(() => String(props.name || '?').trim().slice(0, 1) || '?')
const style = computed(() => ({ width: `${props.size}px`, height: `${props.size}px`, fontSize: `${Math.max(13, props.size * .38)}px` }))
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
  background: var(--brand-soft);
  color: var(--brand-deep);
  font-weight: 600;
  line-height: 1;
}
</style>
