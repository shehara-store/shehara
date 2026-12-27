import { createFileRoute, redirect } from "@tanstack/react-router";

// شهارة ستور متجر واحد: صفحات المتاجر القديمة تُحوَّل إلى كل المنتجات.
export const Route = createFileRoute("/vendor/$id")({
  beforeLoad: () => {
    throw redirect({ to: "/products", replace: true, statusCode: 301 });
  },
});
