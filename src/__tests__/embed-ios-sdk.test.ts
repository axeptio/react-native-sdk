import { execFileSync } from 'child_process';
import path from 'path';

const SCRIPT = path.resolve(__dirname, '../../scripts/embed-ios-sdk-check.rb');

const run = (args: string[] = []) =>
  JSON.parse(execFileSync('ruby', [SCRIPT, ...args], { encoding: 'utf8' }));

const URL = 'https://github.com/axeptio/axeptio-ios-sdk';

describe('axeptio_embed_ios_sdk (Podfile post_install step)', () => {
  it('adds the AxeptioSDK package product to the app target so Xcode embeds it (React Native >= 0.75)', () => {
    const result = run(['--with-spm-helper']);

    expect(result.packages).toEqual([
      { url: URL, requirement: { kind: 'exactVersion', version: '2.5.2' } },
    ]);
    expect(result.app).toEqual({
      products: [{ product: 'AxeptioSDK', url: URL }],
      linked: ['AxeptioSDK'],
    });
    expect(result.extension).toEqual({ products: [], linked: [] });
    expect(result.saves).toBe(1);
  });

  it('changes nothing when it runs again on the same project', () => {
    const result = run(['--with-spm-helper', '--runs', '2']);

    expect(result.packages).toHaveLength(1);
    expect(result.app.products).toHaveLength(1);
    expect(result.app.linked).toHaveLength(1);
    expect(result.saves).toBe(1);
  });

  it('does nothing below React Native 0.75, where CocoaPods embeds the AxeptioIOSSDK pod', () => {
    const result = run();

    expect(result.packages).toEqual([]);
    expect(result.app).toEqual({ products: [], linked: [] });
    expect(result.saves).toBe(0);
  });
});
