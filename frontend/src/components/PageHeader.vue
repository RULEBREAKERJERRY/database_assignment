<script setup lang="ts">
defineProps<{ title: string; subtitle?: string; badge?: string }>()
</script>

<template>
  <div class="page-header">
    <div class="header-copy">
      <div class="title-row">
        <h1>{{ title }}</h1>
        <span v-if="badge" class="header-badge">{{ badge }}</span>
      </div>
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
  align-items: center;
  justify-content: space-between;
  gap: 20px;
  margin-bottom: 22px;
}
.header-copy { min-width: 0; }
.title-row {
  display: flex;
  align-items: center;
  gap: 10px;
  flex-wrap: wrap;
}
h1 {
  margin: 0;
  color: var(--text);
  font-size: clamp(22px, 2.4vw, 27px);
  font-weight: 700;
  letter-spacing: -0.025em;
  line-height: 1.25;
}
.header-badge {
  display: inline-flex;
  align-items: center;
  padding: 3px 10px;
  border-radius: 999px;
  background: var(--brand-soft);
  color: var(--brand);
  font-size: 12px;
  font-weight: 600;
}
p {
  margin: 6px 0 0;
  color: var(--muted);
  font-size: 13.5px;
  line-height: 1.5;
}
.page-header-actions {
  display: flex;
  flex: none;
  align-items: center;
  gap: 10px;
}
@media (max-width: 680px) {
  .page-header { align-items: flex-start; flex-direction: column; }
}
</style>
