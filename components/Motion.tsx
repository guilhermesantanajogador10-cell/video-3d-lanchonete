"use client";

import { useEffect } from "react";

/**
 * Toda a coreografia de rolagem fica aqui, lendo atributos data-*.
 * As seções continuam sendo HTML puro do servidor: sem JavaScript, ou com
 * movimento reduzido, a página aparece completa e empilhada.
 */
export function Motion() {
  useEffect(() => {
    let dispose = () => {};
    let cancelled = false;

    const header = document.querySelector<HTMLElement>("[data-header]");
    let last = window.scrollY;
    const onScroll = () => {
      const y = window.scrollY;
      if (!header) return;
      header.dataset.solid = String(y > 40);
      if (Math.abs(y - last) > 6) {
        header.dataset.hidden = String(y > last && y > 500);
        last = y;
      }
    };
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });

    if (!window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      Promise.all([import("gsap"), import("gsap/ScrollTrigger")])
        .then(async ([{ gsap }, { ScrollTrigger }]) => {
          if (cancelled) return;
          gsap.registerPlugin(ScrollTrigger);
          ScrollTrigger.config({ ignoreMobileResize: true });
          await document.fonts.ready;
          if (cancelled) return;
          dispose = choreograph(gsap, ScrollTrigger);
        })
        // Se a biblioteca não carregar, volta para a versão empilhada e legível.
        .catch(() => document.documentElement.classList.remove("js"));
    }

    return () => {
      cancelled = true;
      window.removeEventListener("scroll", onScroll);
      dispose();
    };
  }, []);

  return null;
}

type Gsap = typeof import("gsap").gsap;
type Trigger = typeof import("gsap/ScrollTrigger").ScrollTrigger;

function choreograph(gsap: Gsap, ScrollTrigger: Trigger) {
  const mm = gsap.matchMedia();
  const all = (s: string, root: ParentNode = document) =>
    Array.from(root.querySelectorAll<HTMLElement>(s));

  mm.add("(prefers-reduced-motion: no-preference)", () => {
    // Títulos: revelação por máscara com o corte da marca.
    all("[data-rise]").forEach((el) => {
      if (el.getBoundingClientRect().top < window.innerHeight * 0.85) return;
      gsap.fromTo(
        el,
        { clipPath: "polygon(-5% 0%, 105% 0%, 105% 0%, -5% 0%)", y: 70 },
        {
          clipPath: "polygon(-5% -10%, 105% -10%, 105% 118%, -5% 118%)",
          y: 0,
          duration: 1.2,
          ease: "expo.out",
          clearProps: "clipPath,transform",
          scrollTrigger: { trigger: el, start: "top 86%", once: true },
        },
      );
    });

    // Parallax dos aparelhos e do "G".
    all("[data-drift]").forEach((el) => {
      gsap.to(el, {
        yPercent: Number(el.dataset.drift),
        ease: "none",
        scrollTrigger: {
          trigger: el.closest("section"),
          start: () => (el.closest(".hero") ? "top top" : "top bottom"),
          end: "bottom top",
          scrub: true,
        },
      });
    });

    // Comparação: a espera, o corte, o site respondendo.
    const shift = document.querySelector<HTMLElement>("[data-shift]");
    if (shift) {
      const on = shift.querySelector<HTMLElement>(".shift-layer--on")!;
      const tl = gsap.timeline({
        defaults: { ease: "power2.out" },
        scrollTrigger: { trigger: shift, start: "top 25%", end: "bottom bottom", scrub: 0.5 },
      });
      tl.from(all("[data-msg]", shift), { autoAlpha: 0, y: 24, duration: 0.5, stagger: 0.55 }, 0)
        .from(all('[data-line="off"]', shift), { opacity: 0.18, duration: 0.5, stagger: 0.6 }, 0.2)
        .fromTo(on, { "--wipe": 1 }, { "--wipe": 0, duration: 2.4, ease: "none" }, 3.6)
        .from(all("[data-item]", shift), { autoAlpha: 0, x: 40, duration: 0.5, stagger: 0.18 }, 4.9)
        .from(all('[data-line="on"]', shift), { opacity: 0, x: 30, duration: 0.5, stagger: 0.25 }, 5.2)
        .from("[data-order]", { yPercent: 105, duration: 0.7 }, 6.2)
        .to({}, { duration: 0.9 });
    }

    // Processo: o contorno do "G" se completa e o azul preenche na aprovação.
    const process = document.querySelector<HTMLElement>("[data-process]");
    if (process) {
      const paths = all("[data-draw] path", process);
      gsap.set(paths, { strokeDasharray: 1, strokeDashoffset: 1 });
      gsap.set("[data-fill]", { clipPath: "inset(100% 0% 0% 0%)" });
      gsap
        .timeline({
          defaults: { ease: "none" },
          scrollTrigger: {
            trigger: process.querySelector("ol"),
            start: "top 75%",
            end: "bottom 70%",
            scrub: 0.6,
          },
        })
        .to(paths, { strokeDashoffset: 0, duration: 3, stagger: 0.4 })
        .to("[data-fill]", { clipPath: "inset(0% 0% 0% 0%)", duration: 1.1 }, 3.1);
    }
  });

  // Portfólio horizontal preso à rolagem. No toque, fica o deslize nativo.
  mm.add(
    "(min-width: 1024px) and (hover: hover) and (prefers-reduced-motion: no-preference)",
    () => {
      const reel = document.querySelector<HTMLElement>("[data-reel]");
      const rail = reel?.querySelector<HTMLElement>(".rail");
      if (!reel || !rail) return;
      const distance = () => Math.max(0, rail.scrollWidth - document.documentElement.clientWidth);
      const size = () => reel.style.setProperty("--reel", `${distance()}px`);
      size();
      ScrollTrigger.addEventListener("refreshInit", size);

      const move = gsap.to(rail, {
        x: () => -distance(),
        ease: "none",
        scrollTrigger: {
          trigger: reel,
          start: "top top",
          end: "bottom bottom",
          scrub: true,
          invalidateOnRefresh: true,
        },
      });
      all("[data-glide]", rail).forEach((el) => {
        gsap.fromTo(
          el,
          { xPercent: Number(el.dataset.glide) },
          {
            xPercent: -Number(el.dataset.glide),
            ease: "none",
            scrollTrigger: {
              trigger: el.closest("li"),
              containerAnimation: move,
              start: "left right",
              end: "right left",
              scrub: true,
            },
          },
        );
      });

      // Teclado: ao focar um painel fora da tela, a página rola até ele.
      const onFocus = (e: FocusEvent) => {
        const panel = (e.target as HTMLElement).closest("li");
        if (!panel) return;
        reel.querySelector(".reel-stage")!.scrollLeft = 0;
        const top = reel.getBoundingClientRect().top + window.scrollY;
        window.scrollTo({ top: top + Math.min(panel.offsetLeft, distance()) });
      };
      rail.addEventListener("focusin", onFocus);
      return () => {
        rail.removeEventListener("focusin", onFocus);
        ScrollTrigger.removeEventListener("refreshInit", size);
        reel.style.removeProperty("--reel");
      };
    },
  );

  // Só com mouse: rolagem suave e botões magnéticos.
  mm.add("(hover: hover) and (pointer: fine) and (prefers-reduced-motion: no-preference)", () => {
    let alive = true;
    let stop = () => {};
    import("lenis").then(({ default: Lenis }) => {
      if (!alive) return;
      const lenis = new Lenis({ lerp: 0.12, anchors: true });
      const tick = (t: number) => lenis.raf(t * 1000);
      lenis.on("scroll", ScrollTrigger.update);
      gsap.ticker.add(tick);
      gsap.ticker.lagSmoothing(0);
      stop = () => {
        gsap.ticker.remove(tick);
        lenis.destroy();
      };
    });

    const offs = all("[data-magnetic]").map((el) => {
      const x = gsap.quickTo(el, "x", { duration: 0.6, ease: "power3.out" });
      const y = gsap.quickTo(el, "y", { duration: 0.6, ease: "power3.out" });
      const onMove = (e: PointerEvent) => {
        const r = el.getBoundingClientRect();
        x((e.clientX - r.left - r.width / 2) * 0.22);
        y((e.clientY - r.top - r.height / 2) * 0.32);
      };
      const onLeave = () => {
        x(0);
        y(0);
      };
      el.addEventListener("pointermove", onMove);
      el.addEventListener("pointerleave", onLeave);
      return () => {
        el.removeEventListener("pointermove", onMove);
        el.removeEventListener("pointerleave", onLeave);
      };
    });

    return () => {
      alive = false;
      stop();
      offs.forEach((f) => f());
    };
  });

  ScrollTrigger.refresh();
  // Quem chega por um link com âncora cai no lugar certo depois das medidas.
  if (location.hash.length > 1) document.getElementById(location.hash.slice(1))?.scrollIntoView();

  return () => mm.revert();
}
