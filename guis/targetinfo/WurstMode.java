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
import net.minecraft.entity.c;
import rise.event.EventLink;
import rise.event.Listener;
import rise.event.impl.Render2DEvent;
import rise.module.Mode;
import rise.module.impl.player.HealthBypass;
import rise.module.impl.render.TargetInfo;
import rise.util.math.Vector2d;

public class WurstMode
extends Mode<TargetInfo> {
    private TargetInfo axu;
    @EventLink
    public final Listener<Render2DEvent> ayz = render2DEvent -> {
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
        ajf.d(d2, d3, 185.0, 34.0, ajd.d(Color.WHITE, 100));
        WurstMode.aHu.fontRendererObj.a("Name: " + string2, d2 + 4.0, d3 + 4.0, Color.BLACK.getRGB());
        this.axu.asZ.aKs = new Vector2d(185.0, 50.0);
        a a2 = (a)c2;
        HealthBypass healthBypass = this.e(HealthBypass.class);
        float f2 = healthBypass != null && healthBypass.isEnabled() ? HealthBypass.B(a2) : a2.getHealth();
        double d4 = Math.min(!this.axu.atc ? 0.0 : ahr.a(f2, 1), (double)a2.getMaxHealth());
        ajf.d(d2 + 4.0, d3 + 16.0, 177.0 * (d4 / (double)a2.getMaxHealth()), 10.0, Color.ORANGE);
    };

    public WurstMode(String string, TargetInfo targetInfo) {
        super(string, targetInfo);
    }
}

