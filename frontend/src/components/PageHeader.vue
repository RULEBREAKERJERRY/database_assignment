<script setup lang="ts">
defineProps<{ title: string; subtitle?: string }>()
</script>

<template>
  <div class="page-header">
    <div>
      <h1>{{ title }}</h1>
      <p v-if="subtitle">{{ subtitle }}</p>
    </div>
    <div v-if="$slots.default" class="page-header-actions">
      <slot />
    </div>
  </div>
</template>

<style scoped>
.page-header {
  display: flex;
  align-items: flex-end;
  justify-content: space-between;
  gap: 20px;
  margin-bottom: 28px;
}
h1 {
  margin: 0;
  color: var(--text);
  font-size: clamp(26px, 3vw, 34px);
  font-weight: 650;
  letter-spacing: -.025em;
  line-height: 1.2;
}
p {
  margin: 8px 0 0;
  color: var(--muted);
  font-size: 14px;
}
.page-header-actions {
  display: flex;
  flex: none;
  gap: 10px;
}
@media (max-width: 640px) {
  .page-header { align-items: flex-start; flex-direction: column; }
}
</style>
