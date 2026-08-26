const isCI = process.env.CI === 'true';

module.exports = {
  packagerConfig: {
    icon: 'assets/icon',
    osxSign: isCI ? {} : undefined,
    osxNotarize: isCI
      ? {
          appleApiKey: process.env.APPLE_API_KEY,
          appleApiKeyId: process.env.APPLE_API_KEY_ID,
          appleApiIssuer: process.env.APPLE_API_ISSUER,
        }
      : undefined,
  },
  makers: [
    {
      name: '@electron-forge/maker-zip',
      platforms: ['darwin'],
    },
  ],
};
