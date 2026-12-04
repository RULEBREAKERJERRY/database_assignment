<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import samplePoster from '../assets/sample-video-poster.webp'
import AppIcon from './AppIcon.vue'

const props = defineProps<{ filePath?: string, coverPath?: string, priority?: boolean }>()
const container = ref<HTMLElement | null>(null)
const canvas = ref<HTMLCanvasElement | null>(null)
const inRange = ref(false)
const frameReady = ref(false)
const loadFailed = ref(false)
const coverFailed = ref(false)
const hasChosenCover = computed(() => Boolean(props.coverPath && !coverFailed.value))
const isSample = computed(() => false)
let observer: IntersectionObserver | undefined

watch([() => props.filePath, () => props.coverPath], () => {
  frameReady.value = false
  loadFailed.value = false
  coverFailed.value = false
})

onMounted(() => {
  if (props.priority || typeof IntersectionObserver === 'undefined' || !container.value) {
    inRange.value = true
    return
  }
  observer = new IntersectionObserver(([entry]) => {
    if (!entry.isIntersecting) return
    inRange.value = true
    observer?.disconnect()
  }, { rootMargin: '160px' })
  observer.observe(container.value)
})

onBeforeUnmount(() => observer?.disconnect())

function seekToCover(event: Event) {
  const video = event.currentTarget as HTMLVideoElement
  const time = Math.min(video.duration * 0.15, 4)
  if (Number.isFinite(time) && time > 0) video.currentTime = time
}

function paintFirstFrame(event: Event) {
  const video = event.currentTarget as HTMLVideoElement
  if (!video.seeking && video.currentTime === 0) paintFrame(event)
}

function paintFrame(event: Event) {
  const video = event.currentTarget as HTMLVideoElement
  const target = canvas.value
  const context = target?.getContext('2d')
  if (!target || !context || !video.videoWidth || !video.videoHeight || frameReady.value) return

  const scale = Math.min(1, 480 / Math.max(video.videoWidth, video.videoHeight))
  target.width = Math.max(1, Math.round(video.videoWidth * scale))
  target.height = Math.max(1, Math.round(video.videoHeight * scale))
  context.drawImage(video, 0, 0, target.width, target.height)
  frameReady.value = true
}
</script>

<template>
  <div ref="container" class="video-cover" :class="{ 'has-preview': hasChosenCover || isSample || frameReady }" aria-hidden="true">
    <img
      v-if="hasChosenCover"
      :key="coverPath"
      :src="coverPath"
      alt=""
      :loading="priority ? 'eager' : 'lazy'"
      @error="coverFailed = true" />
    <img
      v-else-if="isSample"
      :src="samplePoster"
      alt=""
      width="960"
      height="540"
      :loading="priority ? 'eager' : 'lazy'" />
    <canvas v-else v-show="frameReady" ref="canvas" />
    <video
      v-if="inRange && filePath && !hasChosenCover && !isSample && !frameReady && !loadFailed"
      :key="filePath"
      :src="filePath"
      class="cover-source"
      preload="metadata"
      muted
      playsinline
      tabindex="-1"
      @loadedmetadata="seekToCover"
      @loadeddata="paintFirstFrame"
      @seeked="paintFrame"
      @error="loadFailed = true" />
    <span v-if="!hasChosenCover && !isSample && !frameReady" class="cover-mark">
      <AppIcon name="play" :size="20" />
    </span>
  </div>
</template>

<style scoped>
.video-cover {
  position: relative;
  display: grid;
  width: 100%;
  height: 100%;
  min-height: inherit;
  place-items: center;
  overflow: hidden;
  background: #17171a;
}
.video-cover:not(.has-preview)::before,
.video-cover:not(.has-preview)::after {
  position: absolute;
  width: 180px;
  height: 180px;
  border-radius: 50%;
  background: color-mix(in srgb, var(--brand) 16%, transparent);
  content: "";
}
.video-cover::before { top: -90px; right: -50px; }
.video-cover::after { bottom: -105px; left: -60px; background: rgb(255 255 255 / 7%); }
.video-cover img,
.video-cover canvas {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  object-fit: cover;
}
.cover-source {
  position: absolute;
  width: 1px;
  height: 1px;
  pointer-events: none;
  opacity: 0;
}
.cover-mark {
  position: relative;
  z-index: 1;
  display: grid;
  width: 52px;
  height: 52px;
  place-items: center;
  border: 1px solid rgb(255 255 255 / 20%);
  border-radius: 50%;
  background: rgb(255 255 255 / 9%);
  color: #fff;
}
</style>
