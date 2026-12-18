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

describe('axeptio_embed_ios_sdk with an existing AxeptioSDK reference', () => {
  it('pins an existing reference to the SDK URL back to exact version 2.5.2', () => {
    const result = run([
      '--with-spm-helper',
      '--existing-requirement',
      '2.4.9',
    ]);

    expect(result.packages).toEqual([
      { url: URL, requirement: { kind: 'exactVersion', version: '2.5.2' } },
    ]);
    expect(result.app.products).toEqual([{ product: 'AxeptioSDK', url: URL }]);
    expect(result.saves).toBe(1);
  });

  it('leaves a linked product pinned to 2.5.2 unchanged', () => {
    const result = run([
      '--with-spm-helper',
      '--existing-requirement',
      '2.5.2',
      '--linked',
    ]);

    expect(result.packages).toHaveLength(1);
    expect(result.app).toEqual({
      products: [{ product: 'AxeptioSDK', url: URL }],
      linked: ['AxeptioSDK'],
    });
    expect(result.saves).toBe(0);
  });

  it('links an existing AxeptioSDK product that is not in the Frameworks phase', () => {
    const result = run([
      '--with-spm-helper',
      '--existing-requirement',
      '2.5.2',
    ]);

    expect(result.app).toEqual({
      products: [{ product: 'AxeptioSDK', url: URL }],
      linked: ['AxeptioSDK'],
    });
    expect(result.saves).toBe(1);
  });

  it('fails when the app already uses an AxeptioSDK product from another package', () => {
    const result = run(['--with-spm-helper', '--foreign-product']);

    expect(result.error).toMatch(/AxeptioSDK/);
    expect(result.error).toContain('https://example.com/fork/axeptio-ios-sdk');
    expect(result.error).toContain(URL);
  });
});
