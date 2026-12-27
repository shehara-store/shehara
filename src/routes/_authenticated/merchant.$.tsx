import { createFileRoute, redirect } from "@tanstack/react-router";

// الروابط القديمة تحت /merchant/* تُحوَّل إلى حساب العميل.
export const Route = createFileRoute("/_authenticated/merchant/$")({
  beforeLoad: () => {
    throw redirect({ to: "/account", replace: true });
  },
});
