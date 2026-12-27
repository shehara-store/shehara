import type { CapacitorConfig } from "@capacitor/cli";

// المتجر يُعرض من الخادم، لذلك يفتح تطبيق أندرويد عنوان المتجر المنشور مباشرة.
// يمكن تغييره عند البناء عبر المتغير CAP_SERVER_URL.
const serverUrl = process.env["CAP_SERVER_URL"] ?? "https://www.shehara.store";

const config: CapacitorConfig = {
  appId: "com.shehara.store",
  appName: "شهارة ستور",
  webDir: "dist",
  backgroundColor: "#0E4D64",
  server: {
    url: serverUrl,
    cleartext: false,
    androidScheme: "https",
    allowNavigation: ["*.shehara.store", "shehara.lovable.app", "*.lovable.app", "*.supabase.co", "accounts.google.com"],
  },
  android: {
    backgroundColor: "#0E4D64",
  },
  plugins: {
    SplashScreen: {
      launchShowDuration: 1200,
      backgroundColor: "#0E4D64",
      androidScaleType: "CENTER_CROP",
      showSpinner: false,
    },
  },
};

export default config;
