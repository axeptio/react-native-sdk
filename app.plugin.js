const fs = require('fs');
const path = require('path');
const { withDangerousMod } = require('expo/config-plugins');

const { addAxeptioEmbedStep } = require('./plugin/axeptioIosSdkPodfile');

function withAxeptioIosSdk(config) {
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
