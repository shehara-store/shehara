import { createFileRoute, redirect } from "@tanstack/react-router";

// شهارة ستور متجر واحد: لوحة التاجر القديمة تُحوَّل إلى حساب العميل.
export const Route = createFileRoute("/_authenticated/merchant")({
  beforeLoad: () => {
    throw redirect({ to: "/account", replace: true });
  },
});
