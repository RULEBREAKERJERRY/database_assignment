<script setup lang="ts">
import { nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'

const props = withDefaults(
  defineProps<{
    hasMore: boolean
    loading?: boolean
    count?: number
    endText?: string
  }>(),
  {
    loading: false,
    count: 0,
    endText: '已经到底啦'
  }
)

const emit = defineEmits<{
  (e: 'load-more'): void
}>()

const sentinel = ref<HTMLElement | null>(null)
let observer: IntersectionObserver | null = null
let intersecting = false

function tryTrigger() {
  if (intersecting && props.hasMore && !props.loading) {
    emit('load-more')
  }
}

function checkViewportFill() {
  if (!props.hasMore || props.loading || !sentinel.value) return
  const rect = sentinel.value.getBoundingClientRect()
  if (rect.top <= window.innerHeight + 220) {
    intersecting = true
    emit('load-more')
  }
}

onMounted(() => {
  if (!sentinel.value) return
  observer = new IntersectionObserver(
    entries => {
      intersecting = entries.some(entry => entry.isIntersecting)
      tryTrigger()
    },
    { rootMargin: '220px 0px' }
  )
  observer.observe(sentinel.value)
})

watch(
  () => [props.loading, props.hasMore, props.count],
  async ([isLoading, more]) => {
    if (!isLoading && more) {
      await nextTick()
      requestAnimationFrame(checkViewportFill)
    }
  }
)

onBeforeUnmount(() => {
  observer?.disconnect()
  observer = null
})
</script>

<template>
  <div ref="sentinel" class="infinite-sentinel" aria-live="polite">
    <div v-if="loading && count > 0" class="sentinel-loading">
      <span class="sentinel-dot" />
      <span class="sentinel-dot" />
      <span class="sentinel-dot" />
      <span>正在加载更多…</span>
    </div>
    <div v-else-if="!hasMore && count > 0" class="sentinel-end">
      <span class="end-line" aria-hidden="true" />
      <span>{{ endText }}</span>
      <span class="end-line" aria-hidden="true" />
    </div>
  </div>
</template>

<style scoped>
.infinite-sentinel {
  display: flex;
  min-height: 28px;
  align-items: center;
  justify-content: center;
  margin-top: 22px;
}

.sentinel-loading {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  color: var(--muted);
  font-size: 13px;
}

.sentinel-dot {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: var(--brand);
  opacity: 0.45;
  animation: sentinel-pulse 1s ease-in-out infinite;
}
.sentinel-dot:nth-child(2) { animation-delay: 0.16s; }
.sentinel-dot:nth-child(3) { animation-delay: 0.32s; }

@keyframes sentinel-pulse {
  0%, 100% { opacity: 0.3; transform: scale(0.85); }
  50% { opacity: 1; transform: scale(1.1); }
}

.sentinel-end {
  display: inline-flex;
  align-items: center;
  gap: 12px;
  color: var(--muted-light);
  font-size: 12.5px;
}
.end-line {
  width: 36px;
  height: 1px;
  background: var(--line);
}
</style>
