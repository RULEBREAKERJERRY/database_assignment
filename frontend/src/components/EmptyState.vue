<script setup lang="ts">
import AppIcon, { type IconName } from './AppIcon.vue'

withDefaults(defineProps<{
  icon?: IconName
  title: string
  description?: string
}>(), { icon: 'video', description: '' })
</script>

<template>
  <div class="empty-state">
    <span class="empty-icon"><AppIcon :name="icon" :size="26" /></span>
    <h3>{{ title }}</h3>
    <p v-if="description">{{ description }}</p>
    <slot />
  </div>
</template>

<style scoped>
.empty-state {
  display: grid;
  justify-items: center;
  gap: 8px;
  padding: 54px 20px;
  color: var(--muted);
  text-align: center;
}
.empty-icon {
  display: grid;
  width: 56px;
  height: 56px;
  place-items: center;
  border-radius: 18px;
  background: var(--surface-subtle);
  color: var(--text-secondary);
}
h3 { margin: 8px 0 0; color: var(--text); font-size: 16px; font-weight: 600; }
p { max-width: 420px; margin: 0; font-size: 13px; line-height: 1.7; }
</style>
