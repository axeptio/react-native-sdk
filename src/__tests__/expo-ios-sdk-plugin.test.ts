const {
  addAxeptioEmbedStep,
} = require('../../example-expo/plugins/axeptioIosSdkPodfile');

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

describe('withAxeptioIosSdk Podfile edit (Expo example)', () => {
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

  it('fails loudly when the Podfile has no post_install hook', () => {
    expect(() => addAxeptioEmbedStep("target 'App' do\nend\n")).toThrow(
      /post_install/
    );
  });
});

export {};
