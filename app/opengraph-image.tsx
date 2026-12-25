import { ImageResponse } from "next/og";
import { G_BOTTOM, G_TOP, G_VIEWBOX } from "@/components/Logo";

export const alt = "Guila Web: sites, cardápios digitais e sistemas para empresas";
export const size = { width: 1200, height: 630 };
export const contentType = "image/png";

export default function OgImage() {
  return new ImageResponse(
    (
      <div style={{ width: "100%", height: "100%", display: "flex", background: "#000", color: "#fff", position: "relative" }}>
        <svg viewBox={G_VIEWBOX} width={860} height={747} style={{ position: "absolute", right: -190, top: -58 }}>
          <path d={G_TOP} fill="#0007FD" />
          <path d={G_BOTTOM} fill="#0007FD" />
        </svg>
        <div style={{ display: "flex", flexDirection: "column", justifyContent: "space-between", padding: 64 }}>
          <div style={{ display: "flex", fontSize: 38 }}>Guila Web</div>
          <div style={{ display: "flex", fontSize: 92, lineHeight: 1, letterSpacing: -4, width: 760 }}>
            Sua empresa merece ir além.
          </div>
        </div>
      </div>
    ),
    size,
  );
}
