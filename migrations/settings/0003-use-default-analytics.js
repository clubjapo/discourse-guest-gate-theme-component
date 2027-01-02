// The forum may have stored the old default (off). Drop it so the default in
// settings.yml applies, both now and if that default is reverted.
export default function migrate(settings) {
  if (settings.get("enable_analytics") === false) {
    settings.delete("enable_analytics");
  }

  return settings;
}
