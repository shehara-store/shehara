import { useEffect, useState } from "react";

import {
  getBranding,
  subscribeBranding,
  type BrandingSettings,
} from "@/lib/branding";

/** الشعار الكامل على خلفية بترولية (الصورة الأولى المعتمدة). */
const LOGO_DARK = "/logo.png";
/** الشعار الكامل على خلفية فاتحة (الصورة الثانية المعتمدة). */
const LOGO_LIGHT = "/logo-light.png";
/** رمز الحقيبة فقط للمساحات الصغيرة. */
const MARK_LIGHT = "/logo-mark.png";
const MARK_DARK = "/icon-192.png";

const LEGACY_STORAGE_PATH = "/storage/v1/object/public/branding/site/";

type BrandLogoProps = {
  size?: number;
  className?: string;
  decorative?: boolean;
  priority?: boolean;
  variant?: "default" | "header" | "sidebar" | "auth";
};

/** يعيد رابطًا مخصصًا رفعته الإدارة، أو null لاستخدام شعار الهوية المعتمد. */
function customSource(source: string | null | undefined): string | null {
  const value = typeof source === "string" ? source.trim() : "";

  if (
    !value ||
    value.includes(LEGACY_STORAGE_PATH) ||
    value === LOGO_DARK ||
    value === LOGO_LIGHT
  ) {
    return null;
  }

  return value;
}

export function BrandLogo({
  size = 48,
  className = "",
  decorative = false,
  priority = false,
  variant = "default",
}: BrandLogoProps) {
  const [branding, setBranding] = useState<BrandingSettings>(getBranding());

  useEffect(() => {
    const unsubscribe = subscribeBranding(setBranding);
    return () => {
      unsubscribe();
    };
  }, []);

  const configured =
    variant === "sidebar"
      ? branding.sidebar_logo_url
      : variant === "auth"
        ? branding.auth_logo_url
        : branding.header_logo_url;

  const custom = customSource(configured);
  const safeSize = Math.max(24, Math.round(size));
  const small = safeSize <= 72;

  const lightSrc = custom ?? (small ? (variant === "header" ? MARK_LIGHT : MARK_DARK) : LOGO_LIGHT);
  const darkSrc = custom ?? (small ? MARK_DARK : LOGO_DARK);

  const imageProps = {
    alt: "شعار شهارة ستور SHEHARA STORE",
    width: safeSize,
    height: safeSize,
    loading: priority ? ("eager" as const) : ("lazy" as const),
    fetchPriority: priority ? ("high" as const) : ("auto" as const),
    decoding: "async" as const,
    draggable: false,
  };

  const imageClass = "relative z-10 h-full w-full shrink-0 select-none object-contain";

  return (
    <span
      className={["relative inline-flex shrink-0 items-center justify-center", className].join(" ")}
      style={{ width: safeSize, height: safeSize }}
    >
      {decorative ? (
        <span
          aria-hidden="true"
          className="pointer-events-none absolute -inset-1 rounded-2xl border border-accent-solid/25"
        />
      ) : null}

      {lightSrc === darkSrc ? (
        <img {...imageProps} src={lightSrc} className={imageClass} />
      ) : (
        <>
          <img {...imageProps} src={lightSrc} className={`${imageClass} dark:hidden`} />
          <img {...imageProps} src={darkSrc} alt="" aria-hidden="true" className={`${imageClass} hidden dark:block`} />
        </>
      )}
    </span>
  );
}

export default BrandLogo;
