<template>
  <button class="dashboard-button" :class="type">
    {{ label }}
  </button>
</template>

<script>
export default {
  name: 'DashboardButton',
  props: {
    label: String,
    type: {
      type: String,
      default: 'secondary', // 'primary' or 'secondary'
    },
  },
};
</script>

<style scoped>
.dashboard-button {
  width: 255px;
  height: 67px;
  border-radius: 20px;
  border: none;
  box-shadow: 0px 4px 4px rgba(0, 0, 0, 0.25);
  font-family: 'Inter', sans-serif;
  font-weight: Bold;
  font-size: 22px;
  text-align: center;
  cursor: pointer;
  transition: transform 0.2s;
}

.dashboard-button:hover {
    transform: translateY(-2px);
}

.dashboard-button.primary {
  background-color: #B65C1F;
  color: #fff;
}

.dashboard-button.primary:hover {
  background-color: #8f4818; /* Darker shade for hover */
}

.dashboard-button.secondary {
  background-color: #d9d9d9;
  color: #333;
}

.dashboard-button.secondary:hover {
  background-color: #bfbfbf; /* Darker shade for hover */
}
</style>
