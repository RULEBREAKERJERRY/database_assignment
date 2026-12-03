<script setup lang="ts">
import { ref } from 'vue'
import { ClickOutside as vClickOutside } from 'element-plus'
import { themes, useThemeStore } from '../stores/theme'
import AppIcon from './AppIcon.vue'

const theme = useThemeStore()
const open = ref(false)
const trigger = ref<HTMLButtonElement>()

function close(restoreFocus = false) {
  if (!open.value) return
  open.value = false
  if (restoreFocus) trigger.value?.focus()
}

function selectTheme(id: string) {
  theme.select(id)
  close(true)
}
</script>

<template>
  <div class="theme-control" v-click-outside="() => close()" @keydown.esc.stop="close(true)">
    <button
      ref="trigger"
      type="button"
      class="icon-btn"
      title="界面主题"
      aria-label="界面主题"
      :aria-expanded="open"
      @click="open = !open">
      <AppIcon name="shirt" :size="18" />
    </button>
    <div v-if="open" class="theme-panel" role="group" aria-label="选择主题">
      <button
        v-for="option in themes"
        :key="option.id"
        type="button"
        class="icon-btn theme-option"
        :title="option.label + '主题'"
        :aria-label="option.label + '主题'"
        :aria-pressed="theme.selected === option.id"
        @click="selectTheme(option.id)">
        <AppIcon :name="option.icon" :size="18" />
      </button>
    </div>
  </div>
</template>
