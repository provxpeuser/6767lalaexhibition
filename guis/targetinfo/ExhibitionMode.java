/*
 * Decompiled with CFR 0.152.
 */
package rise.module.impl.render.targetinfo;

import hackclient.rise.ahr;
import hackclient.rise.ajd;
import hackclient.rise.ajf;
import hackclient.rise.bf;
import java.awt.Color;
import net.minecraft.client.entity.a;
import net.minecraft.client.renderer.GlStateManager;
import net.minecraft.client.renderer.OpenGlHelper;
import net.minecraft.client.renderer.RenderHelper;
import net.minecraft.client.renderer.entity.RenderManager;
import net.minecraft.entity.c;
import net.minecraft.entity.r;
import org.lwjgl.opengl.GL11;
import rise.event.EventLink;
import rise.event.Listener;
import rise.event.impl.Render2DEvent;
import rise.module.Mode;
import rise.module.impl.player.HealthBypass;
import rise.module.impl.render.TargetInfo;
import rise.util.math.Vector2d;

public class ExhibitionMode
extends Mode<TargetInfo> {
    private TargetInfo axu;
    @EventLink
    public final Listener<Render2DEvent> axO = render2DEvent -> {
        boolean bl2;
        if (this.axu == null) {
            this.axu = this.e(TargetInfo.class);
        }
        c c2 = this.axu.by;
        boolean bl3 = bl2 = !this.axu.atc || this.axu.rI.T(1000L);
        if (c2 == null || bl2) {
            return;
        }
        String string = c2.yH();
        String string2 = bf.c(string, string);
        double d2 = this.axu.atb.x;
        double d3 = this.axu.atb.y;
        ajf.d(d2, d3, 140.0, 50.0, new Color(0, 0, 0));
        ajf.d(d2 + 0.5, d3 + 0.5, 139.0, 49.0, new Color(60, 60, 60));
        ajf.d(d2 + 1.5, d3 + 1.5, 137.0, 47.0, new Color(0, 0, 0));
        ajf.d(d2 + 2.0, d3 + 2.0, 136.0, 46.0, new Color(25, 25, 24));
        ExhibitionMode.aHu.fontRendererObj.a(string2, d2 + 40.0, d3 + 6.0, Color.WHITE.getRGB());
        GlStateManager.KH();
        GlStateManager.D(0.7, 0.7, 0.7);
        a a2 = (a)c2;
        HealthBypass healthBypass = this.e(HealthBypass.class);
        float f2 = healthBypass != null && healthBypass.isEnabled() ? HealthBypass.B(a2) : a2.getHealth();
        ExhibitionMode.aHu.fontRendererObj.a("HP: " + Math.round(f2) + " | Dist: " + Math.round(ExhibitionMode.aHu.bki.T(c2)), (d2 + 40.0) * 1.4285714285714286, (d3 + 17.0) * 1.4285714285714286, Color.WHITE.getRGB());
        GlStateManager.KI();
        this.axu.asZ.aKs = new Vector2d(140.0, 50.0);
        double d4 = Math.min(!this.axu.atc ? 0.0 : ahr.a(f2, 1), (double)a2.getMaxHealth());
        Color color = ExhibitionMode.c(f2, a2.getMaxHealth());
        double d5 = d2 + 40.0;
        ajf.d(d5, d3 + 25.0, 91.0, 5.0, ajd.d(color, 50));
        ajf.d(d5, d3 + 25.0, 91.0 * (d4 / (double)a2.getMaxHealth()), 6.0, color);
        ajf.d(d5, d3 + 25.0, 91.0, 1.0, Color.BLACK);
        ajf.d(d5, d3 + 30.0, 91.0, 1.0, Color.BLACK);
        for (int i2 = 0; i2 < 10; ++i2) {
            ajf.d(d5 + (double)(10 * i2), d3 + 25.0, 1.0, 6.0, Color.BLACK);
        }
        ajf.a(d5, d3 + 31.0, -1, a2.VW());
        ajf.a(d5 + 15.0, d3 + 31.0, -1, a2.eG(4));
        ajf.a(d5 + 30.0, d3 + 31.0, -1, a2.eG(3));
        ajf.a(d5 + 45.0, d3 + 31.0, -1, a2.eG(2));
        ajf.a(d5 + 60.0, d3 + 31.0, -1, a2.eG(1));
        GlStateManager.KH();
        GlStateManager.D(0.4, 0.4, 0.4);
        GlStateManager.E((d2 + 20.0) * 2.5, (d3 + 44.0) * 2.5, 100.0);
        ExhibitionMode.a(c2.pn, c2.po, (r)c2);
        GlStateManager.KI();
    };

    public ExhibitionMode(String string, TargetInfo targetInfo) {
        super(string, targetInfo);
    }

    private static Color c(float f2, float f3) {
        Color color = new Color(0, 165, 0);
        if (f2 < f3 / 1.5f) {
            color = new Color(200, 200, 0);
        }
        if (f2 < f3 / 2.5f) {
            color = new Color(200, 155, 0);
        }
        if (f2 < f3 / 4.0f) {
            color = new Color(120, 0, 0);
        }
        return color;
    }

    public static void a(float f2, float f3, r r2) {
        GlStateManager.KJ();
        GL11.glColor4f(1.0f, 1.0f, 1.0f, 1.0f);
        GlStateManager.Kn();
        GlStateManager.KH();
        GlStateManager.j(0.0f, 0.0f, 50.0f);
        GlStateManager.i(-50.0f, 50.0f, 50.0f);
        GlStateManager.d(180.0f, 0.0f, 0.0f, 1.0f);
        float f4 = r2.cxY;
        float f5 = r2.pn;
        float f6 = r2.po;
        float f7 = r2.cya;
        float f8 = r2.pp;
        GlStateManager.d(135.0f, 0.0f, 1.0f, 0.0f);
        RenderHelper.LS();
        GlStateManager.d(-135.0f, 0.0f, 1.0f, 0.0f);
        GlStateManager.d((float)(-Math.atan(f3 / 40.0f) * 20.0), 1.0f, 0.0f, 0.0f);
        r2.cxY = f2 - 0.4f;
        r2.pn = f2 - 0.2f;
        r2.po = f3;
        r2.pp = r2.pn;
        r2.cya = r2.pn;
        GlStateManager.j(0.0f, 0.0f, 0.0f);
        RenderManager renderManager = aHu.Cr();
        renderManager.aC(180.0f);
        renderManager.at(false);
        renderManager.e(r2, 0.0, 0.0, 0.0, 0.0f, 1.0f);
        renderManager.at(true);
        r2.cxY = f4;
        r2.pn = f5;
        r2.po = f6;
        r2.cya = f7;
        r2.pp = f8;
        GlStateManager.KI();
        RenderHelper.LR();
        GlStateManager.KF();
        GlStateManager.cN(OpenGlHelper.bQh);
        GlStateManager.KA();
        GlStateManager.cN(OpenGlHelper.bQg);
        GlStateManager.KJ();
    }
}

