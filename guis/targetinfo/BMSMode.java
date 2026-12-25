/*
 * Decompiled with CFR 0.152.
 */
package rise.module.impl.render.targetinfo;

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

public class BMSMode
extends Mode<TargetInfo> {
    private final agm axs = gc.MAIN.a(22, ge.kG);
    private final agm axt = gc.MAIN.a(22, ge.kG);
    private TargetInfo axu;
    private int axv = 4;
    private int axw = 4;
    private int axx = 4;
    private afq axy = new afq(afr.aJW, 500L);
    private afq axz = new afq(afr.aJN, 500L);
    @EventLink
    public final Listener<Render2DEvent> axA = render2DEvent -> {
        c c2;
        if (this.axu == null) {
            this.axu = this.e(TargetInfo.class);
        }
        if ((c2 = this.axu.by) == null) {
            return;
        }
        boolean bl2 = !this.axu.atc || this.axu.rI.T(1000L);
        this.axy.h(bl2 ? 400L : 850L);
        this.axy.a(bl2 ? afr.aJX : afr.aJW);
        this.axy.S(bl2 ? 0.0 : 1.0);
        if (this.axy.tp() <= 0.0) {
            return;
        }
        String string = c2.yH();
        String string2 = bf.c(string, string);
        double d2 = this.axu.atb.x;
        double d3 = this.axu.atb.y;
        a a2 = (a)c2;
        HealthBypass healthBypass = this.e(HealthBypass.class);
        float f2 = healthBypass != null && healthBypass.isEnabled() ? HealthBypass.B(a2) : a2.getHealth();
        double d4 = Math.min(!this.axu.atc ? 0.0 : ahr.a(f2, 1), (double)a2.getMaxHealth());
        double d5 = Math.max(0, 100);
        this.axz.S(d4 / (double)a2.getMaxHealth() * d5);
        this.axz.a(afr.aJK);
        this.axz.h(250L);
        double d6 = this.axz.tp();
        double d7 = (a2.cxN == 0 ? 0.0f : (float)a2.cxN - BMSMode.aHu.bka.caw) * 0.0f;
        int n2 = 32;
        double d8 = d4 / (double)a2.getMaxHealth() * 100.0;
        double d9 = Math.round(d8);
        double d10 = d7 / 2.0;
        double d11 = (double)(this.axv + n2 + this.axv) + d5 + (double)this.axx + (double)this.axv;
        double d12 = n2 + this.axv * 2;
        this.axu.asZ.o(new Vector2d(d11, d12));
        double d13 = this.axy.tp();
        this.b(gh.REGULAR, 1).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d11 / 2.0) * (1.0 - d13), (d3 + d12 / 2.0) * (1.0 - d13), 0.0);
            GlStateManager.D(d13, d13, 0.0);
            this.sj();
            Color color = aef.su();
            Color color2 = this.sj().sk();
            ajf.a(d2, d3, d11 - 4.0, d12, 6.0, color, color, true);
            this.axt.b(string2, d2 - 28.0 + (double)n2 + (double)this.axw + (double)this.axs.bQ(aho.cf("ui.targethud.name")) + 3.0, d3 + (double)this.axv + (double)this.axx, Color.white.getRGB());
            GlStateManager.KI();
            GlStateManager.KH();
            GlStateManager.E((d2 + d11 / 2.0) * (1.0 - d13), (d3 + d12 / 2.0) * (1.0 - d13), 0.0);
            GlStateManager.D(d13, d13, 0.0);
            ajf.e(ajd.a(Color.RED, Color.WHITE, d7 / 9.0));
            ajf.a(3, d2 + (double)this.axv + d10, d3 + (double)this.axv + d10, (double)n2 - d7, (double)n2 - d7, 20.0, 5.0);
            this.a(a2, d2 + (double)this.axv + d10, d3 + (double)this.axv + d10, (double)n2 - d7);
            ajf.c(d2 + (double)this.axv + (double)n2 + (double)this.axw, d3 + (double)this.axv + (double)n2 - (double)this.axx - 10.0, d5, 12.0, 2.0, Color.darkGray.darker());
            ajf.a(d2 + (double)this.axv + (double)n2 + (double)this.axw, d3 + (double)this.axv + (double)n2 - (double)this.axx - 10.0, d6, 12.0, 2.0, ajd.d(color2, 100), ajd.d(color2, 100), false);
            this.axs.c(d9 + "%", d2 + (double)this.axv + (double)n2 + (double)this.axw + d5 + (double)this.axx - 50.0, d3 + (double)this.axv + (double)n2 - (double)this.axx - 8.0, Color.WHITE.getRGB());
            GlStateManager.KI();
        });
        this.b(gh.BLUR).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d11 / 2.0) * (1.0 - d13), (d3 + d12 / 2.0) * (1.0 - d13), 0.0);
            GlStateManager.D(d13, d13, 0.0);
            ajf.c(d2, d3, d11 - 4.5, d12, 6.0, Color.BLACK);
            GlStateManager.KI();
        });
        this.b(gh.BLOOM).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d11 / 2.0) * (1.0 - d13), (d3 + d12 / 2.0) * (1.0 - d13), 0.0);
            GlStateManager.D(d13, d13, 0.0);
            boolean bl2 = false;
            Color color = this.sj().so();
            Color color2 = this.sj().so();
            ajf.a(d2 + 0.5, d3, d11 - 4.5, d12, 7.0, color, color2, true);
            GlStateManager.KI();
        });
    };
    @EventLink
    public final Listener<TickEvent> axB = tickEvent -> {
        if (this.axu == null) {
            return;
        }
        c c2 = this.axu.by;
        if (c2 == null || this.axy.tp() <= 0.0) {
            return;
        }
        double d2 = (((a)c2).cxN == 0 ? 0.0f : (float)((a)c2).cxN - BMSMode.aHu.bka.caw) * 0.0f;
        if (d2 > 0.0) {
            int n2 = 0;
            while ((double)n2 < d2 * Math.random() / 2.0) {
                ch.a(new aji(new Vector2f((float)(this.axu.atb.x + 20.0), (float)(this.axu.atb.y + 20.0)), new Vector2f((float)(Math.random() - 0.5) * 1.7f, (float)(Math.random() - 0.5) * 1.7f)));
                ++n2;
            }
        }
    };

    public BMSMode(String string, TargetInfo targetInfo) {
        super(string, targetInfo);
    }

    private void a(a a2, double d2, double d3, double d4) {
        ajh.wL();
        ajh.wM();
        this.sj();
        ajf.c(d2, d3, d4, d4, 3.0, aef.su());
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
    }
}

