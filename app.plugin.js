const fs = require('fs');
const path = require('path');

const { addAxeptioEmbedStep } = require('./plugin/axeptioIosSdkPodfile');

// expo is not a dependency of this package: resolve it from the Expo app that
// runs the plugin. Resolving from this file fails when the package is linked
// (file: or workspace symlink), and non-Expo apps never load this file.
function loadConfigPlugins(config) {
  const roots = [
    config._internal && config._internal.projectRoot,
    process.cwd(),
  ];
  const resolved = require.resolve('expo/config-plugins', {
    paths: roots.filter(Boolean),
  });
  return require(resolved);
}

function withAxeptioIosSdk(config) {
  const { withDangerousMod } = loadConfigPlugins(config);
  return withDangerousMod(config, [
    'ios',
    (cfg) => {
      const podfile = path.join(cfg.modRequest.platformProjectRoot, 'Podfile');
      const contents = fs.readFileSync(podfile, 'utf8');
      fs.writeFileSync(podfile, addAxeptioEmbedStep(contents));
      return cfg;
    },
  ]);
}

module.exports = withAxeptioIosSdk;
