import {
  createFileRoute,
} from "@tanstack/react-router";

import {
  HomePage,
} from "@/components/home/HomePage";

export const Route =
  createFileRoute("/")({
    head: () => ({
      meta: [
        {
          title:
            "متجر شهارة ستور | تسوق بلا حدود .. بضمان مباشر",
        },
        {
          name: "description",
          content:
            "شهارة ستور متجر إلكتروني يمني: منتجات نختارها ونبيعها مباشرة بضمان شهارة ستور، مع عروض وتوصيل داخل اليمن.",
        },
        {
          property: "og:title",
          content:
            "متجر شهارة ستور | تسوق بلا حدود .. بضمان مباشر",
        },
        {
          property: "og:description",
          content:
            "شهارة ستور متجر إلكتروني يمني: منتجات نختارها ونبيعها مباشرة بضمان شهارة ستور، مع عروض وتوصيل داخل اليمن.",
        },
      ],
    }),
    component: HomePage,
  });
