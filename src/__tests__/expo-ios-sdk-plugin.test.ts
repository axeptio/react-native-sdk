const { addAxeptioEmbedStep } = require('../../plugin/axeptioIosSdkPodfile');

// Shape of the ios/Podfile that `expo prebuild` generates (Expo 57).
const EXPO_PODFILE = `require File.join(File.dirname(\`node --print "require.resolve('react-native/package.json')"\`), "scripts/react_native_pods")

target 'AxeptioSdkExample' do
  use_expo_modules!

  post_install do |installer|
    react_native_post_install(
      installer,
      config[:reactNativePath],
      :mac_catalyst_enabled => false,
    )
  end
end
`;

describe('Expo config plugin Podfile edit (app.plugin.js)', () => {
  it('requires the SDK helper and calls it first in post_install', () => {
    const podfile: string = addAxeptioEmbedStep(EXPO_PODFILE);
    const lines = podfile.split('\n');

    expect(lines[0]).toContain(
      'require.resolve("@axeptio/react-native-sdk/ios/axeptio_ios_sdk.rb"'
    );
    const hook = lines.findIndex((l) =>
      l.includes('post_install do |installer|')
    );
    expect(lines[hook + 1]).toBe('    axeptio_embed_ios_sdk(installer)');
    expect(podfile).toContain('react_native_post_install(');
  });

  it('does not add the step twice', () => {
    const once: string = addAxeptioEmbedStep(EXPO_PODFILE);
    expect(addAxeptioEmbedStep(once)).toBe(once);
  });

  it('adds the missing require when the Podfile already calls the step', () => {
    const withCall = EXPO_PODFILE.replace(
      'post_install do |installer|\n',
      'post_install do |installer|\n    axeptio_embed_ios_sdk(installer)\n'
    );
    const podfile: string = addAxeptioEmbedStep(withCall);

    expect(podfile.match(/axeptio_ios_sdk\.rb/g)).toHaveLength(1);
    expect(podfile.match(/axeptio_embed_ios_sdk\(installer\)/g)).toHaveLength(
      1
    );
  });

  it('adds the missing call when the Podfile already requires the helper', () => {
    const requireLine = addAxeptioEmbedStep(EXPO_PODFILE).split('\n')[0];
    const podfile: string = addAxeptioEmbedStep(
      `${requireLine}\n${EXPO_PODFILE}`
    );

    expect(podfile.match(/axeptio_ios_sdk\.rb/g)).toHaveLength(1);
    expect(podfile.match(/axeptio_embed_ios_sdk\(installer\)/g)).toHaveLength(
      1
    );
  });

  it('fails loudly when the Podfile has no post_install hook', () => {
    expect(() => addAxeptioEmbedStep("target 'App' do\nend\n")).toThrow(
      /post_install/
    );
  });
});

export {};
