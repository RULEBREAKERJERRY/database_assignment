<script setup lang="ts">
import { onBeforeUnmount, watch } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '../stores/auth'
import AuthCard from './AuthCard.vue'

const auth = useAuthStore()
const router = useRouter()

function onKeydown(event: KeyboardEvent) {
  if (event.key === 'Escape' && auth.dialogVisible) {
    auth.closeAuth()
  }
}

watch(
  () => auth.dialogVisible,
  visible => {
    if (visible) window.addEventListener('keydown', onKeydown)
    else window.removeEventListener('keydown', onKeydown)
  },
  { immediate: true }
)

onBeforeUnmount(() => {
  window.removeEventListener('keydown', onKeydown)
})

function handleSuccess() {
  const target = auth.pendingRedirect
  auth.closeAuth()
  if (target) router.push(target)
}
</script>

<template>
  <Teleport to="body">
    <Transition name="bili-modal">
      <div
        v-if="auth.dialogVisible"
        class="bili-modal-mask"
        @mousedown.self="auth.closeAuth()">
        <AuthCard
          :initial-mode="auth.dialogMode"
          @success="handleSuccess"
          @close="auth.closeAuth()" />
      </div>
    </Transition>
  </Teleport>
</template>

<style scoped>
.bili-modal-mask {
  position: fixed;
  inset: 0;
  z-index: 2000;
  display: grid;
  place-items: center;
  padding: 20px;
  background: rgb(0 0 0 / 50%);
}

.bili-modal-enter-active,
.bili-modal-leave-active {
  transition: opacity 0.18s ease;
}
.bili-modal-enter-active :deep(.tubili-auth-card),
.bili-modal-leave-active :deep(.tubili-auth-card) {
  transition: transform 0.18s cubic-bezier(0.22, 1, 0.36, 1), opacity 0.18s ease;
}
.bili-modal-enter-from,
.bili-modal-leave-to {
  opacity: 0;
}
.bili-modal-enter-from :deep(.tubili-auth-card),
.bili-modal-leave-to :deep(.tubili-auth-card) {
  transform: scale(0.96);
  opacity: 0;
}
</style>
