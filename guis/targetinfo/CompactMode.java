/*
 * Decompiled with CFR 0.152.
 */
package rise.module.impl.render.targetinfo;

import hackclient.rise.aef;
import hackclient.rise.afq;
import hackclient.rise.afr;
import hackclient.rise.agm;
import hackclient.rise.ahr;
import hackclient.rise.ajd;
import hackclient.rise.ajf;
import hackclient.rise.ajh;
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
import rise.module.Mode;
import rise.module.impl.player.HealthBypass;
import rise.module.impl.render.Interface;
import rise.module.impl.render.TargetInfo;
import rise.util.math.Vector2d;

public class CompactMode
extends Mode<TargetInfo> {
    private final agm ayf = gc.MAIN.a(18, ge.kG);
    private TargetInfo axu;
    private final int ayg = 6;
    private final int ayh = 7;
    private final int ayi = 4;
    private final afq ayj = new afq(afr.aJW, 500L);
    private final afq ayk = new afq(afr.aJN, 500L);
    @EventLink
    public final Listener<Render2DEvent> ayl = render2DEvent -> {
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
        this.ayj.h(bl2 ? 400L : 850L);
        this.ayj.a(bl2 ? afr.aJX : afr.aJW);
        this.ayj.S(bl2 ? 0.0 : 1.0);
        if (this.ayj.tp() <= 0.0) {
            return;
        }
        String string = c2.yH();
        String string2 = bf.c(string, string);
        double d2 = this.axu.atb.x;
        double d3 = this.axu.atb.y;
        a a2 = (a)c2;
        HealthBypass healthBypass = this.e(HealthBypass.class);
        float f2 = healthBypass != null && healthBypass.isEnabled() ? HealthBypass.B(a2) : a2.getHealth();
        double d4 = this.ayf.bQ(string2);
        double d5 = Math.min(!this.axu.atc ? 0.0 : ahr.a(f2, 1), (double)a2.getMaxHealth());
        double d6 = Math.max(d4 + 15.0, 70.0);
        this.ayk.S(d5 / (double)a2.getMaxHealth() * d6);
        this.ayk.a(afr.aJK);
        this.ayk.h(250L);
        double d7 = this.ayk.tp();
        double d8 = (double)(a2.cxN == 0 ? 0.0f : (float)a2.cxN - CompactMode.aHu.bka.caw) * 0.5;
        int n2 = 35;
        double d9 = d8 / 2.0;
        double d10 = (double)47 + d6 + 4.0 + 6.0;
        double d11 = 47;
        this.axu.asZ.o(new Vector2d(d10, d11));
        double d12 = this.ayj.tp();
        this.b(gh.REGULAR).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d10 / 2.0) * (1.0 - d12), (d3 + d11 / 2.0) * (1.0 - d12), 0.0);
            GlStateManager.D(d12, d12, 0.0);
            this.sj();
            Color color = aef.su();
            this.sj();
            Color color2 = aef.su();
            Color color3 = this.sj().sk();
            Color color4 = this.sj().sl();
            if (!((Boolean)this.e(Interface.class).arp.xq()).booleanValue()) {
                ajf.c(d2, d3, d10 - 3.5, d11 - 5.0, 8.0, color);
            }
            ajf.a(d2, d3, d10 - 3.5, d11 - 5.0, 8.0, 0.5, ajd.d(this.sj().sk(), 200), ajd.d(this.sj().sl(), 200));
            GlStateManager.KH();
            this.ayf.b(string2, d2 + 6.0 + (double)n2 + 7.0 - 2.5, d3 + 6.0 + 4.0 + 1.0, Color.WHITE.hashCode());
            this.ayf.c(String.valueOf(Math.round(f2)), d2 + (double)n2 + d6 + 4.5, d3 + 6.0 + 4.0 + 1.0, color4.hashCode());
            GlStateManager.KI();
            GlStateManager.KI();
            GlStateManager.KH();
            GlStateManager.E((d2 + d10 / 2.0) * (1.0 - d12), (d3 + d11 / 2.0) * (1.0 - d12), 0.0);
            GlStateManager.D(d12, d12, 0.0);
            double d9 = d2 + 6.0 + (double)n2 + 7.0 - 2.5;
            double d10 = d3 + 6.0 + (double)n2 - 4.0 - 10.0;
            this.sj();
            Color color5 = aef.su();
            this.sj();
            Color color6 = ajd.d(color5, (int)((float)aef.su().getAlpha() / 1.7f));
            this.sj();
            ajf.a(d9, d10, d6, 6.0, 3.0, color6, aef.su(), true);
            ajf.a(d2 + 6.0 + (double)n2 + 7.0 - 2.5, d3 + 6.0 + (double)n2 - 4.0 - 10.0, d7, 6.0, 3.0, color4, color3, false);
            GlStateManager.KI();
        });
        this.b(gh.REGULAR, 1).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d10 / 2.0) * (1.0 - d12), (d3 + d11 / 2.0) * (1.0 - d12), 0.0);
            GlStateManager.D(d12, d12, 0.0);
            ajf.e(ajd.a(Color.RED, Color.WHITE, d8 / 9.0));
            ajf.a(3, d2 + 6.0 + d9 - 2.5, d3 + 6.0 + d9 - 2.5, (double)n2 - d8, (double)n2 - d8, 20.0, this.sj().pW() * 2);
            this.a(a2, d2 + 6.0 + d9 - 2.5, d3 + 6.0 + d9 - 2.5, (double)n2 - d8);
            GlStateManager.KI();
        });
        this.b(gh.BLUR).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d10 / 2.0) * (1.0 - d12), (d3 + d11 / 2.0) * (1.0 - d12), 0.0);
            GlStateManager.D(d12, d12, 0.0);
            ajf.c(d2, d3, d10 - 3.5, d11 - 5.0, 8.0, Color.BLACK);
            GlStateManager.KI();
        });
        this.b(gh.BLOOM).c(() -> {
            GlStateManager.KH();
            GlStateManager.E((d2 + d10 / 2.0) * (1.0 - d12), (d3 + d11 / 2.0) * (1.0 - d12), 0.0);
            GlStateManager.D(d12, d12, 0.0);
            ajf.a(d2, d3, d10 - 3.5, d11 - 5.0, 7.0, 3.0, this.sj().sk(), this.sj().sl());
            GlStateManager.KI();
        });
    };

    public CompactMode(String string, TargetInfo targetInfo) {
        super(string, targetInfo);
    }

    private void a(a a2, double d2, double d3, double d4) {
        ajh.wL();
        ajh.wM();
        double d5 = this.sj().pW() * 2;
        this.sj();
        ajf.c(d2, d3, d4, d4, d5, aef.su());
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

