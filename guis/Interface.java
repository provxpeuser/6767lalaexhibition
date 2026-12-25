/*
 * Decompiled with CFR 0.152.
 * 
 * Could not load the following classes:
 *  lombok.Generated
 */
package rise.module.impl.render;

import hackclient.rise.aef;
import hackclient.rise.agm;
import hackclient.rise.ahr;
import hackclient.rise.cg;
import hackclient.rise.fb;
import hackclient.rise.fh;
import hackclient.rise.gc;
import hackclient.rise.ge;
import hackclient.rise.xq;
import hackclient.rise.xr;
import hackclient.rise.xs;
import hackclient.rise.zx;
import java.awt.Color;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.List;
import java.util.stream.Collectors;
import lombok.Generated;
import rip.vantage.commons.util.time.a;
import rise.Client;
import rise.event.EventLink;
import rise.event.Listener;
import rise.event.impl.ModuleToggleEvent;
import rise.event.impl.PreUpdateEvent;
import rise.event.impl.Render2DEvent;
import rise.module.Category;
import rise.module.Mode;
import rise.module.Module;
import rise.module.ModuleInfo;
import rise.util.math.Vector2d;
import rise.util.math.Vector2f;
import rise.value.BooleanValue;
import rise.value.ModeValue;
import rise.value.NumberValue;
import rise.value.Value;

@ModuleInfo(aliases={"module.render.interface.name"}, description="module.render.interface.description", category=Category.RENDER, autoEnabled=true)
public final class Interface
extends Module {
    private final ModeValue ark = new xq(this, "Mode", this);
    private final ModeValue arl = new xr(this, "Modules to Show", this);
    public BooleanValue arm = new BooleanValue("Suffix", (Module)this, (Boolean)true);
    public BooleanValue arn = new BooleanValue("Lowercase", (Module)this, (Boolean)false);
    public BooleanValue aro = new BooleanValue("Remove Spaces", (Module)this, (Boolean)false);
    public BooleanValue arp = new BooleanValue("Shaders", (Module)this, (Boolean)false);
    public BooleanValue arq = new BooleanValue("Toggle Notifications", (Module)this, (Boolean)false);
    private final NumberValue arr = new NumberValue("Blur Radius", this, (Number)12, (Number)1, (Number)30, (Number)1);
    private final NumberValue ars = new NumberValue("Blur Compression", this, (Number)3.0, (Number)1.0, (Number)10.0, (Number)0.1);
    private final NumberValue art = new NumberValue("Bloom Radius", this, (Number)14, (Number)1, (Number)30, (Number)1);
    private final NumberValue aru = new NumberValue("Bloom Compression", this, (Number)2.0, (Number)1.0, (Number)10.0, (Number)0.1);
    private final NumberValue arv = new NumberValue("Background Alpha", this, (Number)110, (Number)0, (Number)255, (Number)1);
    private final NumberValue arw = new NumberValue("Rounding Radius", this, (Number)5, (Number)0, (Number)20, (Number)0.5);
    private List<zx> arx = new ArrayList<zx>();
    private List<zx> ary = new ArrayList<zx>();
    private ModeValue arz = new xs(this, "Information Type", this);
    private final a arA = new a();
    private final a arB = new a();
    public agm arC = gc.MAIN.a(20, ge.kH);
    public float arD = 12.0f;
    public float arE;
    @EventLink
    public final Listener<fh> onWorldChange = fh2 -> this.mh();
    @EventLink
    public final Listener<fb> arG = fb2 -> this.mh();
    @EventLink
    public final Listener<ModuleToggleEvent> arH = moduleToggleEvent -> {
        if (((Boolean)this.arq.xq()).booleanValue()) {
            cg.a("Toggled", "Toggled " + moduleToggleEvent.dm().getName() + " " + (moduleToggleEvent.dm().isEnabled() ? "on" : "off"), 900);
        }
    };
    a arI = new a();
    @EventLink
    public final Listener<PreUpdateEvent> arJ = preUpdateEvent -> aQf.execute(() -> {
        aef.c(new Color(0, 0, 0, (Boolean)this.arp.xq() != false ? this.mo() : 150));
        if (this.arI.T(15000L)) {
            this.mj();
            this.arI.aX();
        }
        this.arB.aX();
        block0: for (zx zx2 : this.ary) {
            if (zx2.awt == 0.0f) continue;
            for (Value<?> value : zx2.dm().getValues()) {
                if (value instanceof ModeValue) {
                    ModeValue modeValue = (ModeValue)value;
                    String string = ((Mode)modeValue.xq()).getName();
                    if ("Bloxd".equalsIgnoreCase(string)) {
                        zx2.an("Blocks");
                        continue block0;
                    }
                    zx2.an(string);
                    continue block0;
                }
                zx2.an("");
            }
        }
        this.mi();
    });
    @EventLink
    public final Listener<Render2DEvent> arK = render2DEvent -> {
        for (zx object2 : this.arx) {
            float f2;
            float f3 = f2 = ((Mode)this.ark.xq()).getName().equals("Classic") ? 10.0f : 100.0f;
            if (object2.dm().isEnabled()) {
                object2.awt = Math.min(object2.awt + (float)this.arA.aLy() / f2, 10.0f);
                continue;
            }
            object2.awt = Math.max(object2.awt - (float)this.arA.aLy() / f2, 0.0f);
        }
        float f4 = render2DEvent.dz().getScaledWidth();
        Vector2f vector2f = new Vector2f(0.0f, 0.0f);
        for (zx zx2 : this.ary) {
            if (zx2.awt == 0.0f) continue;
            zx2.aws = new Vector2d(f4 - zx2.of() - zx2.og(), vector2f.getY());
            if (!zx2.dm().isEnabled() && zx2.awt < 10.0f) {
                zx2.aws = new Vector2d(f4 + zx2.of() + zx2.og(), vector2f.getY());
            } else {
                vector2f.setY(vector2f.getY() + this.arD);
            }
            float f5 = this.arE;
            float f6 = this.arE;
            zx2.aws.x -= (double)f5;
            zx2.aws.y += (double)f6;
            if (Math.abs(zx2.oc().getX() - zx2.aws.x) > 0.5 || Math.abs(zx2.oc().getY() - zx2.aws.y) > 0.5 || zx2.awt != 0.0f && zx2.awt != 10.0f) {
                zx2.atb.x = ahr.n(zx2.atb.x, zx2.aws.x, 0.015f * (float)this.arA.aLy());
                zx2.atb.y = ahr.n(zx2.atb.y, zx2.aws.y, 0.015f * (float)this.arA.aLy());
                continue;
            }
            zx2.atb = zx2.aws;
        }
        this.arA.aX();
    };

    public Interface() {
        this.mh();
    }

    public void mh() {
        this.arx.clear();
        Client.a.g().eh().stream().sorted(Comparator.comparingDouble(module -> -this.arC.bQ(module.getName()))).forEach(module -> this.arx.add(new zx((Module)module)));
        this.mj();
    }

    public void mi() {
        this.ary = this.arx.stream().filter(zx2 -> zx2.a(this)).sorted(Comparator.comparingDouble(zx2 -> -zx2.of() - zx2.og())).collect(Collectors.toCollection(ArrayList::new));
    }

    public void mj() {
        for (zx zx2 : this.arx) {
            zx2.ao(zx2.dm().getName());
        }
    }

    public int mk() {
        return ((Number)this.arr.xq()).intValue();
    }

    public float ml() {
        return ((Number)this.ars.xq()).floatValue();
    }

    public int mm() {
        return ((Number)this.art.xq()).intValue();
    }

    public float mn() {
        return ((Number)this.aru.xq()).floatValue();
    }

    public int mo() {
        return ((Number)this.arv.xq()).intValue();
    }

    public double mp() {
        return ((Number)this.arw.xq()).doubleValue();
    }

    @Generated
    public ModeValue hn() {
        return this.ark;
    }

    @Generated
    public ModeValue mq() {
        return this.arl;
    }

    @Generated
    public BooleanValue mr() {
        return this.arm;
    }

    @Generated
    public BooleanValue ms() {
        return this.arn;
    }

    @Generated
    public BooleanValue mt() {
        return this.aro;
    }

    @Generated
    public BooleanValue mu() {
        return this.arp;
    }

    @Generated
    public BooleanValue mv() {
        return this.arq;
    }

    @Generated
    public List<zx> mw() {
        return this.arx;
    }

    @Generated
    public List<zx> mx() {
        return this.ary;
    }

    @Generated
    public ModeValue my() {
        return this.arz;
    }

    @Generated
    public a mz() {
        return this.arA;
    }

    @Generated
    public a mA() {
        return this.arB;
    }

    @Generated
    public agm mB() {
        return this.arC;
    }

    @Generated
    public float mC() {
        return this.arD;
    }

    @Generated
    public float mD() {
        return this.arE;
    }

    @Generated
    public Listener<fh> getOnWorldChange() {
        return this.onWorldChange;
    }

    @Generated
    public Listener<fb> mE() {
        return this.arG;
    }

    @Generated
    public Listener<ModuleToggleEvent> mF() {
        return this.arH;
    }

    @Generated
    public a mG() {
        return this.arI;
    }

    @Generated
    public Listener<PreUpdateEvent> mH() {
        return this.arJ;
    }

    @Generated
    public Listener<Render2DEvent> mI() {
        return this.arK;
    }

    @Generated
    public void a(BooleanValue booleanValue) {
        this.arm = booleanValue;
    }

    @Generated
    public void b(BooleanValue booleanValue) {
        this.arn = booleanValue;
    }

    @Generated
    public void c(BooleanValue booleanValue) {
        this.aro = booleanValue;
    }

    @Generated
    public void d(BooleanValue booleanValue) {
        this.arp = booleanValue;
    }

    @Generated
    public void e(BooleanValue booleanValue) {
        this.arq = booleanValue;
    }

    @Generated
    public void n(List<zx> list) {
        this.arx = list;
    }

    @Generated
    public void o(List<zx> list) {
        this.ary = list;
    }

    @Generated
    public void a(ModeValue modeValue) {
        this.arz = modeValue;
    }

    @Generated
    public void a(agm agm2) {
        this.arC = agm2;
    }

    @Generated
    public void a(a a2) {
        this.arI = a2;
    }

    @Generated
    public void n(float f2) {
        this.arD = f2;
    }

    @Generated
    public void o(float f2) {
        this.arE = f2;
    }

    private static /* synthetic */ void a(zx zx2) {
        zx2.atb = zx2.aws;
    }
}

