import { defineConfig, devices } from "@playwright/test";
export default defineConfig({
  testDir: "./site/tests",
  fullyParallel: true,
  use: {
    baseURL: "http://127.0.0.1:4173",
    launchOptions: process.env.TEST_BROWSER
      ? { executablePath: process.env.TEST_BROWSER }
      : {},
  },
  projects: [
    {
      name: "desktop",
      use: {
        ...devices["Desktop Chrome"],
        viewport: { width: 1440, height: 1000 },
      },
    },
    {
      name: "mobile",
      use: { ...devices["iPhone 13"], defaultBrowserType: "chromium" },
    },
  ],
  webServer: {
    command: "npm run preview",
    url: "http://127.0.0.1:4173/papers/",
    reuseExistingServer: !process.env.CI,
  },
});
