import { createFileRoute, redirect } from "@tanstack/react-router";

// إدارة التجار أُلغيت مع التحول إلى متجر واحد.
export const Route = createFileRoute("/admin/vendors")({
  beforeLoad: () => {
    throw redirect({ to: "/admin", replace: true });
  },
});
