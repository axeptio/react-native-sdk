// Pure Podfile edit for the Expo config plugin in app.plugin.js (no expo import, so it is unit-tested).
// On React Native >= 0.75 the Axeptio iOS SDK 2.5.2 comes from Swift Package
// Manager as a dynamic framework, which static pods do not embed in the app:
// without this step the app crashes at launch ("dyld: Library not loaded").
// Inject the SDK's Podfile helper into the prebuild-generated ios/Podfile and
// call it in post_install, so AxeptioSDK.framework is linked and embedded.
const REQUIRE_LINE = `require Pod::Executable.execute_command('node', ['-p', 'require.resolve("@axeptio/react-native-sdk/ios/axeptio_ios_sdk.rb", {paths: [process.argv[1]]})', __dir__]).strip`;
const CALL_LINE = '    axeptio_embed_ios_sdk(installer)';

function addAxeptioEmbedStep(contents) {
  if (contents.includes('axeptio_embed_ios_sdk(installer)')) {
    return contents;
  }
  const updated = contents.replace(
    /^(\s*post_install do \|installer\|\n)/m,
    `$1${CALL_LINE}\n`
  );
  if (updated === contents) {
    throw new Error(
      '@axeptio/react-native-sdk config plugin: could not find "post_install do |installer|" in ios/Podfile — the Axeptio iOS SDK embed step was not injected'
    );
  }
  return `${REQUIRE_LINE}\n${updated}`;
}

module.exports = { addAxeptioEmbedStep };
