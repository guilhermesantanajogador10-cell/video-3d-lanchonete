import { Closing, Footer } from "@/components/Closing";
import { Faq } from "@/components/Faq";
import { Header } from "@/components/Header";
import { Hero } from "@/components/Hero";
import { Mark } from "@/components/Logo";
import { Motion } from "@/components/Motion";
import { Portfolio } from "@/components/Portfolio";
import { Process } from "@/components/Process";
import { Services } from "@/components/Services";
import { Shift } from "@/components/Shift";
import { faq, services } from "@/lib/content";
import { site, siteUrl } from "@/lib/site";

const jsonLd = {
  "@context": "https://schema.org",
  "@graph": [
    {
      "@type": "ProfessionalService",
      "@id": `${siteUrl}/#guilaweb`,
      name: site.name,
      url: siteUrl,
      logo: `${siteUrl}/icon.svg`,
      image: `${siteUrl}/opengraph-image`,
      description: site.description,
      telephone: `+${site.whatsapp}`,
      sameAs: [site.instagram],
      makesOffer: services.map((s) => ({
        "@type": "Offer",
        itemOffered: { "@type": "Service", name: s.name, description: s.text },
      })),
    },
    {
      "@type": "FAQPage",
      mainEntity: faq.map((f) => ({
        "@type": "Question",
        name: f.q,
        acceptedAnswer: { "@type": "Answer", text: f.a },
      })),
    },
  ],
};

export default function Page() {
  return (
    <>
      <a
        href="#conteudo"
        className="fixed top-2 left-2 z-[60] -translate-y-24 bg-paper px-4 py-3 text-ink focus:translate-y-0"
      >
        Pular para o conteúdo
      </a>
      <div className="intro" aria-hidden>
        <Mark className="w-[min(52vw,17rem)] overflow-visible" />
      </div>
      <Header />
      <main id="conteudo">
        <Hero />
        <Shift />
        <Services />
        <Portfolio />
        <Process />
        <Faq />
        <Closing />
      </main>
      <Footer />
      <Motion />
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd).replace(/</g, "\\u003c") }}
      />
    </>
  );
}
