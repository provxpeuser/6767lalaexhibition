/*
 * Decompiled with CFR 0.152.
 */
package rise.module.impl.render.targetinfo;

import hackclient.rise.afq;
import hackclient.rise.afr;
import hackclient.rise.ahr;
import hackclient.rise.ajd;
import hackclient.rise.ajf;
import hackclient.rise.bf;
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
import rise.module.impl.render.TargetInfo;

public final class NovolineMode
extends Mode<TargetInfo> {
    private TargetInfo aym;
    private final afq ayn = new afq(afr.aJN, 500L);
    private final afq ayo = new afq(afr.aJO, 300L);
    private c ayp = null;
    private double ayq = 0.0;
    @EventLink
    private final Listener<Render2DEvent> ayr = render2DEvent -> {
        boolean bl2;
        if (this.aym == null) {
            this.aym = this.e(TargetInfo.class);
        }
        c c2 = this.aym.by;
        boolean bl3 = bl2 = !this.aym.atc || this.aym.rI.T(1000L);
        if (c2 == null || bl2) {
            this.ayn.aX();
            this.ayo.aX();
            this.ayp = null;
            return;
        }
        double d2 = this.aym.atb.x;
        double d3 = this.aym.atb.y;
        a a2 = (a)c2;
        HealthBypass healthBypass = this.e(HealthBypass.class);
        float f2 = healthBypass != null && healthBypass.isEnabled() ? HealthBypass.B(a2) : a2.getHealth();
        double d4 = Math.min(!this.aym.atc ? 0.0 : ahr.a(f2, 1), (double)a2.getMaxHealth());
        double d5 = a2.getMaxHealth();
        double d6 = d4 / d5 * 100.0;
        String string = c2.yH();
        String string2 = bf.c(string, string);
        double d7 = NovolineMode.aHu.fontRendererObj.bQ(string2);
        double d8 = 74.0;
        double d9 = d8 + d7;
        if (this.ayp != c2) {
            this.ayo.aX();
            this.ayo.V(this.ayq);
            this.ayo.S(d9);
            this.ayp = c2;
        } else {
            this.ayo.S(d9);
        }
        double d10 = this.ayo.tp();
        double d11 = 42.0;
        ajf.d(d2, d3, d10, d11, new Color(40, 40, 40, 255));
        NovolineMode.aHu.fontRendererObj.b(string2, d2 + 44.0, d3 + 10.0, Color.WHITE.getRGB());
        double d12 = 26.0 + d7;
        ajf.d(d2 + 44.0, d3 + 22.0, d12, 11.0, new Color(21, 21, 21, 150));
        double d13 = d12 * (d4 / d5);
        this.ayn.S(d13);
        double d14 = this.ayn.tp();
        ajf.d(d2 + 44.0, d3 + 22.0, d14, 11.0, ajd.a(this.sj().sl(), 0.5f));
        double d15 = d13;
        ajf.d(d2 + 44.0, d3 + 22.0, d15, 11.0, this.sj().sk());
        String string3 = String.format("%.1f%%", d6);
        double d16 = NovolineMode.aHu.fontRendererObj.bQ(string3);
        NovolineMode.aHu.fontRendererObj.b(string3, d2 + 44.0 + d12 / 2.0 - d16 / 2.0, d3 + 24.5, Color.WHITE.getRGB());
        if (this.oq()) {
            this.b(gh.BLOOM).c(() -> {
                ajf.d(d2 + 44.0, d3 + 22.0, d15, 11.0, this.sj().sk());
                ajf.d(d2 + 44.0, d3 + 22.0, d14, 11.0, ajd.a(this.sj().sl(), 0.5f));
            });
        }
        if (c2 instanceof a) {
            this.a(a2, d2 + 1.0, d3 + 1.0, 40.0);
        }
        this.ayq = d10;
    };

    public NovolineMode(String string, TargetInfo targetInfo) {
        super(string, targetInfo);
    }

    private void a(a a2, double d2, double d3, double d4) {
        boolean bl2;
        if (this.aym == null) {
            this.aym = this.e(TargetInfo.class);
        }
        c c2 = this.aym.by;
        boolean bl3 = bl2 = !this.aym.atc || this.aym.rI.T(1000L);
        if (c2 == null || bl2) {
            return;
        }
        GlStateManager.uk();
        GlStateManager.R(770, 771);
        GlStateManager.e(516, 0.0f);
        GlStateManager.Kz();
        HealthBypass healthBypass = this.e(HealthBypass.class);
        float f2 = healthBypass != null && healthBypass.isEnabled() ? HealthBypass.B(a2) : a2.getHealth();
        cm cm2 = this.aym.atc && f2 > 0.0f ? a2.DP() : RenderSkeleton.Om();
        aHu.Cc().a(cm2);
        b.drawScaledCustomSizeModalRect((int)d2, (int)d3, 8.0f, 8.0f, 8.0f, 8.0f, (int)d4, (int)d4, 64.0f, 64.0f);
        b.drawScaledCustomSizeModalRect((int)d2, (int)d3, 40.0f, 8.0f, 8.0f, 8.0f, (int)d4, (int)d4, 64.0f, 64.0f);
        GlStateManager.ul();
    }

    private Color op() {
        return this.sj().sk();
    }

    private boolean oq() {
        return true;
    }
}

