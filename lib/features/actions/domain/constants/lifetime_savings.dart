/// Counted in the all-time total only. Mirrored in `syncOfflineLogs.ts`.
const lifetimeSavingActionIds = {
  'electric_car_purchase',
  'used_car_purchase',
  'install_led_bulb',
  'fix_leak',
  'install_rain_collector',
};

/// The part of [co2Grams] that counts on the day of the log.
int dailyCo2Grams(String actionId, int co2Grams) =>
    lifetimeSavingActionIds.contains(actionId) ? 0 : co2Grams;
