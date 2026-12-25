/*
 * Decompiled with CFR 0.152.
 */
package rise.module.impl.render.targetinfo;

import hackclient.rise.aai;
import hackclient.rise.aef;
import hackclient.rise.afq;
import hackclient.rise.afr;
import hackclient.rise.agm;
import hackclient.rise.aho;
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
import net.minecraft.client.entity.a;
import net.minecraft.client.gui.b;
import net.minecraft.client.renderer.GlStateManager;
import net.minecraft.client.renderer.entity.RenderSkeleton;
import net.minecraft.entity.c;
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

public class CreidaModernMode
extends Mode<TargetInfo> {
    private final BooleanValue axC = new BooleanValue("Particles", (Mode<?>)this, (Boolean)true);
    private final agm axD = gc.MAIN.a(22, ge.kG);
    private final agm axE = gc.MAIN.a(22, ge.kH);
    private final ModeValue axF = new aai(this, "Background Mode", this);
    private TargetInfo axu;
    private final int axG = 10;
    private final int axH = 6;
    private final int axI = 4;
    private final afq axJ = new afq(afr.aJW, 500L);
    private final afq axK = new afq(afr.aJN, 500L);
    private final afq axL = new afq(afr.aJF, 300L);
    @EventLink
    public final Listener<Render2DEvent> axM = render2DEvent -> {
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
        this.axJ.h(bl2 ? 400L : 850L);
        this.axJ.a(bl2 ? afr.aJX : afr.aJW);
        this.axJ.S(bl2 ? 0.0 : 1.0);
        if (this.axJ.tp() <= 0.0) {
            return;
        }
        String string = c2.yH();
        String string2 = bf.c(string, string);
        double d2 = this.axu.atb.x;
        double d3 = this.axu.atb.y;
        a a2 = (a)c2;
        HealthBypass healthBypass = this.e(HealthBypass.class);
        float f2 = healthBypass != null && healthBypass.isEnabled() ? HealthBypass.B(a2) : a2.getHealth();
        double d4 = this.axE.bQ(string2);
        double d5 = Math.min(!this.axu.atc ? 0.0 : ahr.a(f2, 1), (double)a2.getMaxHealth());
        double d6 = this.axE.bQ(String.valueOf(d5));
        double d7 = Math.max(d4 + 35.0 - d6, 75.0);
        this.axK.S(d5 / (double)a2.getMaxHealth() * d7);
        this.axK.a(afr.aJK);
        this.axK.h(250L);
        double d8 = this.axK.tp();
        double d9 = (double)(a2.cxN == 0 ? 0.0f : (float)a2.cxN - CreidaModernMode.aHu.bka.caw) * 0.5;
        int n2 = 32;
        this.axL.S(d9 / 2.0);
        double d10 = this.axL.tp();
        double d11 = (double)52 + d7 + 4.0 + d6 + 10.0;
        double d12 = 42;
        this.axu.asZ.o(new Vector2d(d11, d12));
        double d13 = this.axJ.tp();
        this.b(gh.REGULAR).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d11 / 2.0) * (1.0 - d13), (d3 + d12 / 2.0) * (1.0 - d13), 0.0);
            GlStateManager.D(d13, d13, 0.0);
            this.sj();
            Color color = aef.su();
            this.sj();
            Color color2 = aef.su();
            Color color3 = this.sj().sk();
            Color color4 = this.sj().sl();
            if (((Mode)this.axF.xq()).getName().equals("Tint")) {
                Color color5 = this.sj().k(new Vector2d(d2, d3));
                Color color6 = this.sj().k(new Vector2d(d2, d3 + d12));
                color = new Color(color5.getRed() / 5, color5.getGreen() / 5, color5.getBlue() / 5, 128);
                color2 = new Color(color6.getRed() / 5, color6.getGreen() / 5, color6.getBlue() / 5, 128);
            } else if (((Mode)this.axF.xq()).getName().equals("Solid")) {
                Color color7 = this.sj().sk();
                Color color8 = this.sj().sl();
                color = new Color(color7.getRed(), color7.getGreen(), color7.getBlue(), 128);
                color2 = new Color(color8.getRed(), color8.getGreen(), color8.getBlue(), 128);
                color3 = new Color(255, 255, 255);
                color4 = new Color(164, 164, 164);
            }
            ajf.a(d2 + 3.0, d3 + 5.0, d11 - 1.0, d12, 11.0, color, color2, true);
            this.axD.b(aho.cf("ui.targethud.name"), d2 + 10.0 + (double)n2 + 6.0, d3 + 10.0 + 4.0 + 2.0, Color.WHITE.hashCode());
            this.axE.b(string2, d2 + 10.0 + (double)n2 + 6.0 + (double)this.axD.bQ(aho.cf("ui.targethud.name")) + 3.0, d3 + 10.0 + 4.0 + 2.5, color3.hashCode());
            GlStateManager.KI();
            GlStateManager.KH();
            GlStateManager.E((d2 + d11 / 2.0) * (1.0 - d13), (d3 + d12 / 2.0) * (1.0 - d13), 0.0);
            GlStateManager.D(d13, d13, 0.0);
            double d10 = d2 + 10.0 + (double)n2 + 6.0;
            double d11 = d3 + 10.0 + (double)n2 - 4.0 - 7.0;
            this.sj();
            Color color9 = aef.su();
            this.sj();
            Color color10 = ajd.d(color9, (int)((float)aef.su().getAlpha() / 1.7f));
            this.sj();
            ajf.a(d10, d11, d7, 6.5, 3.5, color10, aef.su(), true);
            ajf.b(d2 + 10.0 + (double)n2 + 6.0, d3 + 10.0 + (double)n2 - 4.0 - 7.0, d8, 6.5, 3.5, color4, color3, false);
            this.axE.b(String.valueOf(d5), d2 + 10.0 + (double)n2 + 6.0 + d7 + 4.0, d3 + 10.0 + (double)n2 - 4.0 - 8.0, color3.hashCode());
            GlStateManager.KI();
        });
        this.b(gh.REGULAR, 1).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d11 / 2.0) * (1.0 - d13), (d3 + d12 / 2.0) * (1.0 - d13), 0.0);
            GlStateManager.D(d13, d13, 0.0);
            ajf.e(ajd.a(Color.RED, Color.WHITE, d9 / 9.0));
            ajf.a(3, d2 + 10.0 + d10, d3 + 10.0 + d10, (double)n2 - d9, (double)n2 - d9, 20.0, this.sj().pW() * 2);
            this.axL.S(d9 / 2.0);
            double d9 = this.axL.tp() == 0.0 ? 1.0 : this.axL.tp();
            System.out.println(this.axL.tp());
            this.a(a2, d2 + 10.0 + d9 / 2.0, d3 + 10.0 + d9 / 2.0, (double)n2 - d9 / 2.0);
            GlStateManager.KI();
        });
        this.b(gh.BLUR).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d11 / 2.0) * (1.0 - d13), (d3 + d12 / 2.0) * (1.0 - d13), 0.0);
            GlStateManager.D(d13, d13, 0.0);
            ajf.c(d2 + 3.0, d3 + 5.0, d11 - 1.0, d12, 11.0, Color.BLACK);
            GlStateManager.KI();
        });
        this.b(gh.BLOOM).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d11 / 2.0) * (1.0 - d13), (d3 + d12 / 2.0) * (1.0 - d13), 0.0);
            GlStateManager.D(d13, d13, 0.0);
            ajf.c(d2 + 3.5, d3 + 5.5, d11 - 2.0, d12 - 1.0, 12.0, this.sj().so());
            Color color = this.sj().sk();
            Color color2 = this.sj().sl();
            ajf.b(d2 + 10.0 + (double)n2 + 6.0, d3 + 10.0 + (double)n2 - 4.0 - 7.0, d8, 6.0, 3.0, ajd.d(color2, 255), ajd.d(color, 255), false);
            GlStateManager.KI();
        });
    };
    @EventLink
    public final Listener<TickEvent> axN = tickEvent -> {
        if (this.axu == null) {
            return;
        }
        c c2 = this.axu.by;
        if (c2 == null || this.axJ.tp() <= 0.0 || !((Boolean)this.axC.xq()).booleanValue()) {
            return;
        }
        double d2 = (double)(((a)c2).cxN == 0 ? 0.0f : (float)((a)c2).cxN - CreidaModernMode.aHu.bka.caw) * 0.5;
        if (d2 > 0.0) {
            int n2 = 0;
            while ((double)n2 < d2 * Math.random() / 2.0) {
                ch.a(new aji(new Vector2f((float)(this.axu.atb.x + 20.0), (float)(this.axu.atb.y + 20.0)), new Vector2f((float)(Math.random() - 0.5) * 1.7f, (float)(Math.random() - 0.5) * 1.7f)));
                ++n2;
            }
        }
    };

    public CreidaModernMode(String string, TargetInfo targetInfo) {
        super(string, targetInfo);
    }

    private void a(a a2, double d2, double d3, double d4) {
        ajh.wL();
        ajh.wM();
        this.sj();
        ajf.c(d2, d3, d4, d4, 7.0, aef.su());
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

