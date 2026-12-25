/*
 * Decompiled with CFR 0.152.
 */
package rise.module.impl.render.targetinfo;

import hackclient.rise.aal;
import hackclient.rise.aef;
import hackclient.rise.afq;
import hackclient.rise.afr;
import hackclient.rise.agm;
import hackclient.rise.ahr;
import hackclient.rise.ajd;
import hackclient.rise.ajf;
import hackclient.rise.ajh;
import hackclient.rise.aji;
import hackclient.rise.bf;
import hackclient.rise.ch;
import hackclient.rise.gc;
import hackclient.rise.ge;
import hackclient.rise.gh;
import java.awt.Color;
import net.minecraft.client.gui.b;
import net.minecraft.client.renderer.GlStateManager;
import net.minecraft.client.renderer.entity.RenderSkeleton;
import net.minecraft.enchantment.a;
import net.minecraft.enchantment.l;
import net.minecraft.entity.c;
import net.minecraft.entity.r;
import net.minecraft.item.co;
import net.minecraft.item.cp;
import net.minecraft.item.cq;
import net.minecraft.util.cm;
import rise.event.EventLink;
import rise.event.Listener;
import rise.event.impl.Render2DEvent;
import rise.event.impl.TickEvent;
import rise.module.Mode;
import rise.module.impl.player.HealthBypass;
import rise.module.impl.render.TargetInfo;
import rise.util.math.Vector2d;
import rise.util.math.Vector2f;
import rise.value.BooleanValue;
import rise.value.ModeValue;

public class ModernMode
extends Mode<TargetInfo> {
    private final BooleanValue axP = new BooleanValue("Particles", (Mode<?>)this, (Boolean)true);
    private final agm axQ = gc.MAIN.a(22, ge.kG);
    private final agm axR = gc.MAIN.a(22, ge.kH);
    private final ModeValue axS = new aal(this, "Background Mode", this);
    private static final float axT = 0.01f;
    private static final float axU = 0.8f;
    private static final int axV = 256;
    private long axW = 0L;
    private float axX = 0.0f;
    private TargetInfo axu;
    private final int axY = 8;
    private final int axZ = 7;
    private final int aya = 4;
    private final afq ayb = new afq(afr.aJW, 500L);
    private final afq ayc = new afq(afr.aJN, 500L);
    @EventLink
    public final Listener<Render2DEvent> ayd = render2DEvent -> {
        if (this.axu == null) {
            this.axu = this.e(TargetInfo.class);
        }
        this.b(gh.BLOOM).c(ch::ci);
        this.b(gh.REGULAR, 1).c(ch::cj);
        c c2 = this.axu.by;
        if (c2 == null) {
            return;
        }
        boolean bl2 = !this.axu.atc || this.axu.rI.T(1000L);
        this.ayb.h(bl2 ? 400L : 850L);
        this.ayb.a(bl2 ? afr.aJX : afr.aJW);
        this.ayb.S(bl2 ? 0.0 : 1.0);
        if (this.ayb.tp() <= 0.0) {
            return;
        }
        String string = c2.yH();
        String string2 = bf.c(string, string);
        float f2 = this.on();
        String string3 = f2 > 0.0f ? "Winning:" : "Losing:";
        double d2 = this.axu.atb.x;
        double d3 = this.axu.atb.y;
        double d4 = this.axR.bQ(string2);
        double d5 = this.axQ.bQ(string3);
        net.minecraft.client.entity.a a2 = (net.minecraft.client.entity.a)c2;
        HealthBypass healthBypass = this.e(HealthBypass.class);
        float f3 = healthBypass != null && healthBypass.isEnabled() ? HealthBypass.B(a2) : a2.getHealth();
        double d6 = Math.min(!this.axu.atc ? 0.0 : ahr.a(f3, 1), (double)a2.getMaxHealth());
        double d7 = this.axR.bQ(String.valueOf(d6));
        double d8 = Math.max(d5 + d4 + 35.0 - d7, 65.0);
        this.ayc.S(d6 / (double)a2.getMaxHealth() * d8);
        this.ayc.a(afr.aJK);
        this.ayc.h(250L);
        double d9 = this.ayc.tp();
        double d10 = (double)(a2.cxN == 0 ? 0.0f : (float)a2.cxN - ModernMode.aHu.bka.caw) * 0.5;
        int n2 = 32;
        double d11 = d10 / 2.0;
        double d12 = (double)48 + d8 + 4.0 + d7 + 8.0;
        double d13 = 48;
        this.axu.asZ.o(new Vector2d(d12, d13));
        double d14 = this.ayb.tp();
        this.b(gh.REGULAR).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d12 / 2.0) * (1.0 - d14), (d3 + d13 / 2.0) * (1.0 - d14), 0.0);
            GlStateManager.D(d14, d14, 0.0);
            Color color = aef.su();
            Color color2 = aef.su();
            Color color3 = this.sj().sk();
            Color color4 = this.sj().sl();
            if (((Mode)this.axS.xq()).getName().equals("Tint")) {
                Color color5 = this.sj().k(new Vector2d(d2, d3));
                Color color6 = this.sj().k(new Vector2d(d2, d3 + d13));
                color = new Color(color5.getRed() / 5, color5.getGreen() / 5, color5.getBlue() / 5, 128);
                color2 = new Color(color6.getRed() / 5, color6.getGreen() / 5, color6.getBlue() / 5, 128);
            } else if (((Mode)this.axS.xq()).getName().equals("Solid")) {
                Color color7 = this.sj().sk();
                Color color8 = this.sj().sl();
                color = new Color(color7.getRed(), color7.getGreen(), color7.getBlue(), 128);
                color2 = new Color(color8.getRed(), color8.getGreen(), color8.getBlue(), 128);
                color3 = new Color(255, 255, 255);
                color4 = new Color(164, 164, 164);
            }
            ajf.a(d2, d3, d12 - 1.0, d13, 16.0, color, color2, true);
            this.axQ.b(string3, d2 + 8.0 + (double)n2 + 7.0, d3 + 8.0 + 4.0 + 2.0, Color.WHITE.hashCode());
            this.axR.b(string2, d2 + 8.0 + (double)n2 + 7.0 + d5 + 3.0, d3 + 8.0 + 4.0 + 2.5, color3.hashCode());
            GlStateManager.KI();
            GlStateManager.KH();
            GlStateManager.E((d2 + d12 / 2.0) * (1.0 - d14), (d3 + d13 / 2.0) * (1.0 - d14), 0.0);
            GlStateManager.D(d14, d14, 0.0);
            double d11 = d2 + 8.0 + (double)n2 + 7.0;
            double d12 = d3 + 8.0 + (double)n2 - 4.0 - 7.0;
            Color color9 = ajd.d(aef.su(), (int)((float)aef.su().getAlpha() / 1.7f));
            this.sj();
            ajf.a(d11, d12, d8, 6.0, 3.0, color9, aef.su(), true);
            ajf.a(d2 + 8.0 + (double)n2 + 7.0, d3 + 8.0 + (double)n2 - 4.0 - 7.0, d9, 6.0, 3.0, color4, color3, true);
            this.axR.b(String.valueOf(d6), d2 + 8.0 + (double)n2 + 7.0 + d8 + 4.0, d3 + 8.0 + (double)n2 - 4.0 - 8.0, color3.hashCode());
            GlStateManager.KI();
        });
        this.b(gh.REGULAR, 1).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d12 / 2.0) * (1.0 - d14), (d3 + d13 / 2.0) * (1.0 - d14), 0.0);
            GlStateManager.D(d14, d14, 0.0);
            ajf.e(ajd.a(Color.RED, Color.WHITE, d10 / 9.0));
            ajf.a(3, d2 + 8.0 + d11, d3 + 8.0 + d11, (double)n2 - d10, (double)n2 - d10, 20.0, this.sj().pW() * 2);
            this.a((net.minecraft.client.entity.a)c2, d2 + 8.0 + d11, d3 + 8.0 + d11, (double)n2 - d10);
            GlStateManager.KI();
        });
        this.b(gh.BLUR).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d12 / 2.0) * (1.0 - d14), (d3 + d13 / 2.0) * (1.0 - d14), 0.0);
            GlStateManager.D(d14, d14, 0.0);
            ajf.c(d2, d3, d12 - 1.0, d13, 16.0, Color.BLACK);
            GlStateManager.KI();
        });
        this.b(gh.BLOOM).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d12 / 2.0) * (1.0 - d14), (d3 + d13 / 2.0) * (1.0 - d14), 0.0);
            GlStateManager.D(d14, d14, 0.0);
            ajf.c(d2 + 0.5, d3 + 0.5, d12 - 2.0, d13 - 1.0, 17.0, this.sj().so());
            GlStateManager.KI();
        });
    };
    @EventLink
    public final Listener<TickEvent> aye = tickEvent -> {
        if (this.axu == null) {
            return;
        }
        c c2 = this.axu.by;
        if (c2 == null || this.ayb.tp() <= 0.0 || !((Boolean)this.axP.xq()).booleanValue()) {
            return;
        }
        double d2 = (double)(((net.minecraft.client.entity.a)c2).cxN == 0 ? 0.0f : (float)((net.minecraft.client.entity.a)c2).cxN - ModernMode.aHu.bka.caw) * 0.5;
        if (d2 > 0.0) {
            int n2 = 0;
            while ((double)n2 < d2 * Math.random() / 2.0) {
                ch.a(new aji(new Vector2f((float)(this.axu.atb.x + 20.0), (float)(this.axu.atb.y + 20.0)), new Vector2f((float)(Math.random() - 0.5) * 1.7f, (float)(Math.random() - 0.5) * 1.7f)));
                ++n2;
            }
        }
    };

    public ModernMode(String string, TargetInfo targetInfo) {
        super(string, targetInfo);
    }

    private float a(co co2, c c2, c c3) {
        int n2;
        Object object;
        float f2 = 1.0f;
        if (co2 != null) {
            object = co2.bP();
            if (object instanceof cp) {
                f2 = ((cp)object).daB;
            } else if (object instanceof cq) {
                f2 = ((cq)object).daE;
            }
            n2 = l.d(a.ctE.ctU, co2);
            if (n2 > 0) {
                f2 += (float)n2 * 1.25f;
            }
        }
        if (c2 instanceof r) {
            object = (r)c2;
            int n3 = n2 = ((r)object).b(net.minecraft.potion.a.djQ) != null ? ((r)object).b(net.minecraft.potion.a.djQ).ajR() + 1 : 0;
            if (n2 > 0) {
                f2 += (float)n2 * 3.0f;
            }
        }
        if (c3 instanceof r) {
            int n4;
            object = (r)c3;
            float f3 = ((r)object).WC();
            float f4 = Math.min(f3 * 0.04f, 0.8f);
            f2 *= 1.0f - f4;
            int n5 = this.C((r)object);
            int n6 = Math.min(20, (int)Math.ceil((float)Math.min(25, n5) * 0.75f));
            if (n6 > 0) {
                f2 *= 1.0f - (float)n6 * 0.04f;
            }
            int n7 = n4 = ((r)object).b(net.minecraft.potion.a.djW) != null ? ((r)object).b(net.minecraft.potion.a.djW).ajR() + 1 : 0;
            if (n4 > 0) {
                float f5 = Math.min((float)n4 * 0.2f, 0.8f);
                f2 *= 1.0f - f5;
            }
        }
        if (!Float.isFinite(f2)) {
            f2 = 1.0f;
        }
        return Math.max(0.01f, f2);
    }

    private int C(r r2) {
        int n2 = 0;
        for (int i2 = 0; i2 < 4; ++i2) {
            int n3;
            co co2 = r2.eH(i2);
            int n4 = n3 = co2 != null ? l.d(a.ctv.ctU, co2) : 0;
            if (n3 <= 0) continue;
            n2 += this.T(n3);
        }
        return n2;
    }

    private int T(int n2) {
        float f2 = (float)(6 + n2 * n2) * 0.75f / 3.0f;
        return (int)Math.floor(f2);
    }

    private float on() {
        long l2 = System.currentTimeMillis();
        if (l2 - this.axW > 200L) {
            this.axX = this.oo();
            this.axW = l2;
        }
        return this.axX;
    }

    private float oo() {
        int n2;
        c c2 = this.axu.by;
        if (!(c2 instanceof net.minecraft.client.entity.a)) {
            return 0.0f;
        }
        float f2 = Math.max(0.1f, ModernMode.aHu.bki.getHealth());
        net.minecraft.client.entity.a a2 = (net.minecraft.client.entity.a)c2;
        HealthBypass healthBypass = this.e(HealthBypass.class);
        float f3 = healthBypass != null && healthBypass.isEnabled() ? HealthBypass.B(a2) : a2.getHealth();
        float f4 = Math.max(0.1f, f3);
        float f5 = this.a(ModernMode.aHu.bki.VW(), ModernMode.aHu.bki, c2);
        float f6 = this.a(((net.minecraft.client.entity.a)c2).VW(), c2, ModernMode.aHu.bki);
        if (f5 <= 0.01f && f6 <= 0.01f) {
            return 0.0f;
        }
        for (n2 = 0; f2 > 0.0f && f4 > 0.0f && n2 < 256; f4 -= f5, f2 -= f6, ++n2) {
        }
        if (n2 >= 256) {
            return f5 - f6;
        }
        return f2 - f4;
    }

    private void a(net.minecraft.client.entity.a a2, double d2, double d3, double d4) {
        ajh.wL();
        ajh.wM();
        ajf.c(d2, d3, d4, d4, this.sj().pW() * 2, aef.su());
        ajh.aD(1);
        GlStateManager.uk();
        GlStateManager.R(770, 771);
        GlStateManager.e(516, 0.0f);
        GlStateManager.Kz();
        HealthBypass healthBypass = this.e(HealthBypass.class);
        float f2 = healthBypass != null && healthBypass.isEnabled() ? HealthBypass.B(a2) : a2.getHealth();
        cm cm2 = this.axu.atc && f2 > 0.0f ? a2.DP() : RenderSkeleton.Om();
        aHu.Cc().a(cm2);
        b.drawScaledCustomSizeModalRect(d2, d3, 4.0f, 4.0f, 4.0f, 4.0f, d4, d4, 32.0f, 32.0f);
        GlStateManager.ul();
        ajh.wN();
        float f3 = 0.5f;
        ajf.a(d2 - (double)f3, d3 - (double)f3, d4 + (double)(f3 * 2.0f), d4 + (double)(f3 * 2.0f), (double)(this.sj().pW() * 2), 0.5, ajd.d(Color.BLACK, 40));
    }
}

