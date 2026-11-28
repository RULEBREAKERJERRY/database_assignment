<script setup lang="ts">
import samplePoster from '../assets/sample-video-poster.webp'

defineProps<{ filePath?: string, priority?: boolean }>()
</script>

<template>
  <div class="video-cover" aria-hidden="true">
    <img
      v-if="filePath === '/media/videos/sample-demo.mp4'"
      :src="samplePoster"
      alt=""
      width="960"
      height="540"
      :loading="priority ? 'eager' : 'lazy'" />
    <span v-else class="cover-play"></span>
  </div>
</template>

<style scoped>
.video-cover {
  position: relative;
  display: grid;
  place-items: center;
  overflow: hidden;
  width: 100%;
  height: 100%;
  background: radial-gradient(ellipse at 85% 5%, #667c49, transparent 62%),
    linear-gradient(140deg, #193b31, #0d2520);
}
.video-cover img { position: absolute; inset: 0; width: 100%; height: 100%; object-fit: cover; }
.cover-play {
  display: grid;
  place-items: center;
  width: 58px;
  height: 58px;
  border: 1px solid #e5efc377;
  border-radius: 50%;
  background: #132d2680;
}
.cover-play::after {
  content: "";
  margin-left: 4px;
  border-block: 7px solid transparent;
  border-left: 11px solid #e5efc3;
}
</style>
