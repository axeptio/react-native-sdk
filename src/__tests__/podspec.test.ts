import { execFileSync } from 'child_process';
import path from 'path';

const SCRIPT = path.resolve(
  __dirname,
  '../../scripts/podspec-ios-dependency.rb'
);

type PodspecCalls = {
  dependencies: string[][];
  spm_dependencies: {
    pod: string;
    url: string;
    requirement: Record<string, string>;
    products: string[];
  }[];
};

const evaluatePodspec = (args: string[] = []): PodspecCalls =>
  JSON.parse(execFileSync('ruby', [SCRIPT, ...args], { encoding: 'utf8' }));

const iosSdkPods = (calls: PodspecCalls) =>
  calls.dependencies.filter(([name]) => name === 'AxeptioIOSSDK');

describe('react-native-axeptio-sdk.podspec iOS SDK dependency', () => {
  it('uses Swift Package Manager for iOS SDK 2.5.2 when spm_dependency exists (React Native >= 0.75)', () => {
    const calls = evaluatePodspec(['--with-spm-helper']);

    expect(calls.spm_dependencies).toEqual([
      {
        pod: 'react-native-axeptio-sdk',
        url: 'https://github.com/axeptio/axeptio-ios-sdk',
        requirement: { kind: 'exactVersion', version: '2.5.2' },
        products: ['AxeptioSDK'],
      },
    ]);
    expect(iosSdkPods(calls)).toEqual([]);
  });

  it('falls back to the AxeptioIOSSDK 2.4.0 pod from CocoaPods trunk without spm_dependency (React Native < 0.75)', () => {
    const calls = evaluatePodspec();

    expect(calls.spm_dependencies).toEqual([]);
    expect(iosSdkPods(calls)).toEqual([['AxeptioIOSSDK', '2.4.0']]);
  });
});
