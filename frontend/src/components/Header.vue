<template>
  <header class="header">
    <div class="header-left">
      <button class="menu-btn" @click="toggleSidebar">
        <span class="menu-icon-line"></span>
        <span class="menu-icon-line"></span>
        <span class="menu-icon-line"></span>
      </button>
      <h1 class="header-title">YJS 工單監控 Work Order Monitor</h1>
    </div>
  </header>
</template>

<script setup>
import { toggleSidebar } from '../store/sidebar';
</script>

<style scoped>
.header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 0 20px;
  height: 62px;
  background: #fff;
  box-shadow: 0 4px 4px rgba(0, 0, 0, 0.1);
  width: 100%;
  position: relative;
  z-index: 100;
}

.header-left {
  display: flex;
  align-items: center;
}

.menu-btn {
  background: none;
  border: none;
  cursor: pointer;
  padding: 0;
  margin-right: 15px;
}

.menu-icon-line {
  display: block;
  width: 21px;
  height: 2px;
  background-color: #000;
  margin: 5px 0;
}

.header-title {
  font-family: 'Inter', sans-serif;
  font-weight: Bold;
  font-size: 24px;
  color: #B65C1F;
}
</style>
