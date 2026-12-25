/*
 * Decompiled with CFR 0.152.
 */
package rise.module.impl.player;

import hackclient.rise.aep;
import hackclient.rise.afq;
import hackclient.rise.afr;
import hackclient.rise.afs;
import hackclient.rise.ahu;
import hackclient.rise.aiv;
import hackclient.rise.ajf;
import hackclient.rise.ajj;
import hackclient.rise.akp;
import hackclient.rise.akq;
import hackclient.rise.ala;
import hackclient.rise.ale;
import hackclient.rise.bm;
import hackclient.rise.bs;
import hackclient.rise.cb;
import hackclient.rise.ci;
import hackclient.rise.ev;
import hackclient.rise.fe;
import hackclient.rise.fs;
import hackclient.rise.gh;
import hackclient.rise.tp;
import java.awt.Color;
import java.util.ArrayList;
import java.util.List;
import java.util.function.Consumer;
import net.minecraft.block.Block;
import net.minecraft.block.BlockAir;
import net.minecraft.block.BlockBed;
import net.minecraft.block.BlockLiquid;
import net.minecraft.block.state.IBlockState;
import net.minecraft.client.renderer.GlStateManager;
import net.minecraft.client.renderer.RenderGlobal;
import net.minecraft.init.Blocks;
import net.minecraft.network.aj;
import net.minecraft.network.play.a;
import net.minecraft.network.play.client.i;
import net.minecraft.network.play.client.j;
import net.minecraft.network.play.server.an;
import net.minecraft.network.play.server.bc;
import net.minecraft.network.play.server.t;
import net.minecraft.util.ao;
import net.minecraft.util.b;
import net.minecraft.util.bt;
import net.minecraft.util.ce;
import net.minecraft.util.da;
import net.minecraft.world.w;
import org.lwjgl.opengl.GL11;
import rise.Client;
import rise.event.EventLink;
import rise.event.Listener;
import rise.event.impl.PacketReceiveEvent;
import rise.event.impl.PacketSendEvent;
import rise.event.impl.PreMotionEvent;
import rise.event.impl.PreUpdateEvent;
import rise.event.impl.Render3DEvent;
import rise.event.impl.StrafeEvent;
import rise.module.Category;
import rise.module.Mode;
import rise.module.Module;
import rise.module.ModuleInfo;
import rise.module.impl.player.FastBreak;
import rise.util.math.Vector2f;
import rise.value.BooleanValue;
import rise.value.ModeValue;
import rise.value.NumberValue;

@ModuleInfo(aliases={"module.player.breaker.name"}, description="module.player.breaker.description", category=Category.PLAYER)
public class Breaker
extends Module {
    public final ModeValue aew = new ModeValue("Mode", this).a(new Mode[]{new ale("Normal")}).a(new Mode[]{new ale("Instant")}).cr("Normal");
    public final NumberValue aex = new NumberValue("Range", this, (Number)4.5, (Number)1, (Number)6, (Number)0.1);
    public final BooleanValue aey = new BooleanValue("Bed", (Module)this, (Boolean)true);
    public final BooleanValue aez = new BooleanValue("Keep Break Progress When Out Of Range", (Module)this, (Boolean)true);
    public final BooleanValue aeA = new BooleanValue("Cancel velocity whilst breaking, so you don't slow down in air", (Module)this, (Boolean)true);
    public final BooleanValue aeB = new BooleanValue("Delay Velocity Until Bed Broken", (Module)this, (Boolean)false);
    public final BooleanValue aeC = new BooleanValue("Through Walls", (Module)this, (Boolean)true);
    private final BooleanValue aeD = new BooleanValue("Empty Surrounding", (Module)this, (Boolean)false, () -> (Boolean)this.aeC.xq() == false);
    private final BooleanValue aeE = new BooleanValue("Show Best Stand Position", (Module)this, (Boolean)false, () -> (Boolean)this.aeC.xq());
    private final BooleanValue aeF = new BooleanValue("Heypixel", (Module)this, (Boolean)false, () -> (Boolean)this.aeC.xq() == false || (Boolean)this.aeD.xq() == false);
    private final BooleanValue aeG = new BooleanValue("Watchdog Ground Spoof", (Module)this, (Boolean)false);
    public final BooleanValue aeH = new BooleanValue("Attack While Breaking", (Module)this, (Boolean)true);
    private final BooleanValue aeI = new BooleanValue("Show Breaker Percentage", (Module)this, (Boolean)true);
    public final BooleanValue aeJ = new BooleanValue("Rotate", (Module)this, (Boolean)true);
    public final BooleanValue aeK = new BooleanValue("Only Rotate at Start and Stop", (Module)this, (Boolean)true);
    public final BooleanValue aeL = new BooleanValue("Whitelist Own Bed", (Module)this, (Boolean)true);
    public final BooleanValue aeM = new BooleanValue("Slow Down In Air", (Module)this, (Boolean)true);
    private final ala<cb> aeN = new ala("Movement Correction", this);
    public static akp aeO;
    public static akp aeP;
    public static akp aeQ;
    private int adA;
    public static boolean iq;
    public static boolean ir;
    public static boolean aeR;
    private int dm;
    private boolean ji;
    private float aeS;
    public static boolean tv;
    private afq aeT = new afq(afr.aJz, 50L);
    private b aeU;
    private da aeV;
    private int aeW;
    private int aeX;
    private final ArrayList<aj<?>> aeY = new ArrayList();
    private b aeZ;
    private da afa;
    private b afb;
    private boolean afc = false;
    @EventLink
    public final Listener<Render3DEvent> afd = render3DEvent -> {
        if (aeO == null) {
            return;
        }
        if (Client.a.g().c(FastBreak.class).isEnabled() && ((Boolean)this.aeI.xq()).booleanValue()) {
            ci.a((float)(1.21 * (double)this.aeS + (Double)((Number)Client.a.g().c(FastBreak.class).afA.xq()) / 100.0));
        } else if (((Boolean)this.aeI.xq()).booleanValue()) {
            ci.a((float)(1.21 * (double)this.aeS));
        }
        akq akq2 = new akq((int)Math.floor(aeO.getX()), (int)Math.floor(aeO.getY()), (int)Math.floor(aeO.getZ()));
        this.aeT.S(this.aeS);
        this.b(gh.BLOOM).c(() -> {
            GlStateManager.KH();
            GlStateManager.Ki();
            GlStateManager.uk();
            GlStateManager.KA();
            GlStateManager.Km();
            GL11.glDepthMask(false);
            ajf.e(this.sj().sk());
            ajf.g(new net.minecraft.util.a(akq2.xf(), akq2.xg(), akq2.xj(), akq2.xf() + 1, (double)akq2.xg() + 1.0 * this.aeT.tp(), akq2.xj() + 1));
            GlStateManager.Kz();
            GlStateManager.Kl();
            GlStateManager.ul();
            GL11.glDepthMask(true);
            GlStateManager.Kj();
            GlStateManager.KI();
            GlStateManager.KJ();
        });
    };
    @EventLink
    public final Listener<Render3DEvent> afe = render3DEvent -> {
        b b2 = this.aeU;
        if (b2 == null) {
            return;
        }
        net.minecraft.util.a a2 = new net.minecraft.util.a(b2, b2.D(1, 1, 1));
        this.a(a2, this.sj().sk());
        this.b(gh.BLOOM).c(() -> this.a(a2, this.sj().sk()));
    };
    @EventLink(cH=2)
    public final Listener<PacketReceiveEvent> aff = packetReceiveEvent -> {
        aj<a> aj2;
        aj<?> aj3 = packetReceiveEvent.ds();
        if (tv) {
            return;
        }
        if (((Boolean)this.aeB.xq()).booleanValue()) {
            if (aj3 instanceof t) {
                aj2 = (t)aj3;
                if (((t)aj2).getEntityID() == Breaker.aHu.bki.getEntityId() && aeR) {
                    this.afc = true;
                    this.aeY.add(aj3);
                    packetReceiveEvent.cF();
                }
            } else if (aj3 instanceof bc && this.afc) {
                afs.b(Breaker.aHu.bki.aUE, new Object[0]);
                this.aeY.add(aj3);
                packetReceiveEvent.cF();
            }
        }
        if (aeO == null || !((Boolean)this.aeA.xq()).booleanValue()) {
            return;
        }
        if (aj3 instanceof t && ((t)(aj2 = (t)aj3)).getEntityID() == Breaker.aHu.bki.getEntityId()) {
            packetReceiveEvent.cF();
        }
        if (aj3 instanceof an) {
            aj2 = (an)aj3;
            b b2 = ((an)aj2).ahW();
            IBlockState iBlockState = ((an)aj2).zG();
            if (aeO != null && b2.xf() == (int)aeO.getX() && b2.xg() == (int)aeO.getY() && b2.xj() == (int)aeO.getZ() && iBlockState.dg() == Blocks.cOs) {
                aeO = null;
                akp akp2 = this.ka();
                if (akp2 == null) {
                    aeR = false;
                }
            }
        }
    };
    @EventLink(cH=4)
    public final Listener<PacketSendEvent> afg = packetSendEvent -> {
        i i2;
        aj<?> aj2 = packetSendEvent.ds();
        if (aj2 instanceof i) {
            i2 = (i)aj2;
            if (i2.agI() == j.START_DESTROY_BLOCK) {
                this.afb = i2.yY();
            } else if (i2.agI() == j.ABORT_DESTROY_BLOCK || i2.agI() == j.STOP_DESTROY_BLOCK) {
                this.afb = null;
            }
        }
        if (aj2 instanceof i && aeO != null && ((Boolean)this.aeG.xq()).booleanValue() && ((i2 = (i)aj2).agI() == j.START_DESTROY_BLOCK || i2.agI() == j.STOP_DESTROY_BLOCK)) {
            iq = true;
            this.dm = Breaker.aHu.bki.aUE;
        }
    };
    @EventLink(cH=0)
    public final Listener<PreMotionEvent> afh = preMotionEvent -> {
        if (Breaker.aHu.bjS.bGV != 0.0f) {
            // empty if block
        }
        if (iq) {
            bm.blink();
            preMotionEvent.setOnGround(true);
        }
        if (Breaker.aHu.bki.aO && iq) {
            bm.dispatch();
            iq = false;
        }
    };
    @EventLink
    public final Listener<StrafeEvent> afi = strafeEvent -> {
        if (!iq || Breaker.aHu.bki.aO) {
            // empty if block
        }
    };
    @EventLink(cH=4)
    public final Listener<ev> afj = ev2 -> {
        this.aeS = Breaker.aHu.bjS.bGV;
    };
    @EventLink(cH=4)
    public final Listener<PreUpdateEvent> afk = preUpdateEvent -> {
        this.kd();
        if (((Boolean)this.aeB.xq()).booleanValue() && !aeR && this.afc) {
            tv = true;
            this.aeY.forEach((Consumer<aj<?>>)((Consumer<aj>)ahu::q));
            this.aeY.clear();
            this.afc = false;
            tv = false;
            afs.b(Breaker.aHu.bki.aUE, new Object[0]);
        }
        --this.adA;
        if (this.adA > 0) {
            return;
        }
        this.kc();
        if (aeO == null || this.a(Breaker.aHu.bki.aQ(1.0f), this.kj()) > this.kk() || aiv.p(aeO.getX(), aeO.getY(), aeO.getZ()) instanceof BlockAir) {
            this.jY();
            if (this.ji) {
                Breaker.aHu.aLB.ckU.az(false);
                this.ji = false;
            }
            if (aeO == null) {
                return;
            }
        }
        this.kg();
    };
    @EventLink
    public final Listener<fs> afl = fs2 -> {
        if (aeO == null) {
            return;
        }
        b b2 = this.kj();
        da da2 = Breaker.aHu.bki.aQ(1.0f);
        Vector2f vector2f = (Boolean)this.aeJ.xq() != false ? this.kh() : new Vector2f(Breaker.aHu.bki.pn, Breaker.aHu.bki.po);
        double d2 = this.ki();
        if (this.a(da2, b2) > d2) {
            if (!(((Boolean)this.aez.xq()).booleanValue() && Breaker.aHu.bjS.bGY && b2.equals(this.afb))) {
                fs2.a(null);
                return;
            }
            float f2 = aiv.u(b2).a(Breaker.aHu.bki, Breaker.aHu.bkd, b2);
            Breaker.aHu.bjS.bGV = Math.min(Breaker.aHu.bjS.bGV, 1.0f - f2 - 0.001f);
            d2 = this.kk() + 1.0;
        }
        da da3 = Breaker.aHu.bki.t(vector2f.getY(), vector2f.getX());
        da da4 = da2.an(da3.dDW * d2, da3.dDX * d2, da3.dDY * d2);
        ce ce2 = aiv.u(b2).a((w)Breaker.aHu.bkd, b2, da2, da4);
        fs2.a(ce2);
    };
    @EventLink
    public final Listener<fe> afm = fe2 -> {
        double d2 = Breaker.aHu.bki.getDistance(fe2.getPosX(), fe2.getPosY(), fe2.getPosZ());
        if (d2 > 40.0) {
            aeQ = new akp(fe2.getPosX(), fe2.getPosY(), fe2.getPosZ());
        }
    };

    public Breaker() {
        for (cb cb2 : cb.values()) {
            this.aeN.a((cb[])new cb[]{cb2});
        }
        this.aeN.p(cb.OFF);
    }

    @Override
    public void onEnable() {
        aeO = null;
        this.aeS = 0.0f;
        this.adA = 0;
        this.aeU = null;
        this.aeV = null;
        aeR = false;
        this.aeY.clear();
        this.aeY.forEach((Consumer<aj<?>>)((Consumer<aj>)ahu::q));
        this.afc = false;
    }

    @Override
    public void onDisable() {
        aeO = null;
        iq = false;
        aeR = false;
        this.aeU = null;
        this.aeV = null;
        if (!this.aeY.isEmpty()) {
            this.aeY.forEach((Consumer<aj<?>>)((Consumer<aj>)ahu::q));
            this.aeY.clear();
        }
        this.afc = false;
        if (this.ji) {
            Breaker.aHu.aLB.ckU.az(false);
            this.ji = false;
        }
    }

    private void a(net.minecraft.util.a a2, Color color) {
        double d2 = Breaker.aHu.Cr().bZe;
        double d3 = Breaker.aHu.Cr().bZf;
        double d4 = Breaker.aHu.Cr().bZg;
        GlStateManager.KH();
        GlStateManager.Ki();
        GlStateManager.uk();
        GlStateManager.KA();
        GlStateManager.Km();
        GlStateManager.Kp();
        GL11.glDepthMask(false);
        GL11.glLineWidth(1.5f);
        ajf.e(color);
        RenderGlobal.j(a2.af(0.002, 0.002, 0.002).ag(-d2, -d3, -d4));
        GL11.glDepthMask(true);
        GlStateManager.Kq();
        GlStateManager.Kz();
        GlStateManager.Kl();
        GlStateManager.ul();
        GlStateManager.Kj();
        GlStateManager.KI();
        GlStateManager.KJ();
    }

    public void jY() {
        if (aeO != null) {
            if (!(aiv.p(Breaker.aeO.x, Breaker.aeO.y, Breaker.aeO.z) instanceof BlockAir) && !(this.a(Breaker.aHu.bki.aQ(1.0f), this.kj()) > this.kk())) {
                return;
            }
        }
        if (aeP != null && !((Boolean)this.aez.xq()).booleanValue()) {
            Breaker.aHu.bjS.bGV = 0.0f;
        }
        aeP = aeO;
        akp akp2 = this.ka();
        aeR = akp2 != null;
        aeO = akp2;
    }

    public void jZ() {
        b b2 = new b(aeO.getX(), aeO.getY(), aeO.getZ());
        float f2 = aiv.u(b2).a(Breaker.aHu.bki, Breaker.aHu.bkd, b2);
        if (((Boolean)this.aeK.xq()).booleanValue() && Breaker.aHu.bjS.bGV != 0.0f && (double)Breaker.aHu.bjS.bGV <= (double)(1.0f - f2) - 0.001) {
            return;
        }
        if (!((Boolean)this.aeJ.xq()).booleanValue()) {
            return;
        }
        bs.a(this.kh(), 10.0, (cb)((Object)this.aeN.xq()));
    }

    public akp ka() {
        if (aeQ != null && Breaker.aHu.bki.O(aeQ.getX(), aeQ.getY(), aeQ.getZ()) < 1225.0 && ((Boolean)this.aeL.xq()).booleanValue()) {
            return null;
        }
        if (!((Boolean)this.aeC.xq()).booleanValue()) {
            return this.kb();
        }
        int n2 = 0;
        for (int i2 = -5; i2 <= 5; ++i2) {
            for (int i3 = -5; i3 <= 5; ++i3) {
                for (int i4 = -5; i4 <= 5; ++i4) {
                    ce ce2;
                    Block block2 = aiv.q(i2, i3, i4);
                    akp akp2 = new akp(Breaker.aHu.bki.gW + (double)i2, Breaker.aHu.bki.gX + (double)i3, Breaker.aHu.bki.gY + (double)i4);
                    if (!(block2 instanceof BlockBed) || ++n2 <= 1 || (ce2 = aep.c(ajj.d(akp2), ((Number)this.aex.xq()).floatValue())) == null || this.a(Breaker.aHu.bki.aQ(1.0f), new b(akp2.getX(), akp2.getY(), akp2.getZ())) > ((Number)this.aex.xq()).doubleValue()) continue;
                    if (((Boolean)this.aeD.xq()).booleanValue()) {
                        akp akp3 = akp2;
                        double d2 = Double.MAX_VALUE;
                        boolean bl2 = false;
                        int n3 = (Boolean)this.aeF.xq() != false ? 0 : 4;
                        int n4 = (Boolean)this.aeF.xq() != false ? 1 : 0;
                        for (int i5 = -n3; i5 <= n3; ++i5) {
                            for (int i6 = n4; i6 <= 1; ++i6) {
                                for (int i7 = -n3; i7 <= n3; ++i7) {
                                    double d3;
                                    Block block3 = aiv.p(akp2.getX() + (double)i5, akp2.getY() + (double)i6, akp2.getZ() + (double)i7);
                                    if (block3 instanceof BlockBed || bl2 || Breaker.aHu.bki.getDistance(akp2.getX() + (double)i5, akp2.getY() + (double)i6, akp2.getZ()) + (double)i7 > 46.0 || this.a(akp2.x(i5, i6, i7)).stream().noneMatch(block -> block instanceof BlockBed)) continue;
                                    if (block3 instanceof BlockAir || block3 instanceof BlockLiquid) {
                                        bl2 = true;
                                        continue;
                                    }
                                    if (this.a(Breaker.aHu.bki.aQ(1.0f), new b(akp2.getX() + (double)i5, akp2.getY() + (double)i6, akp2.getZ() + (double)i7)) > ((Number)this.aex.xq()).doubleValue() || !((d3 = (double)block3.xZ()) < d2)) continue;
                                    d2 = d3;
                                    akp3 = akp2.x(i5, i6, i7);
                                }
                            }
                        }
                        if (!bl2) {
                            if (akp3.equals(akp2)) {
                                return null;
                            }
                            return akp3;
                        }
                    }
                    return akp2;
                }
            }
        }
        return null;
    }

    private akp kb() {
        tp tp2 = this.a(Breaker.aHu.bki.aQ(1.0f), this.kf());
        if (tp2 == null) {
            return null;
        }
        b b2 = tp2.afo.get(0);
        return new akp((double)b2.xf() + 0.5, (double)b2.xg() + 0.5, (double)b2.xj() + 0.5);
    }

    private tp a(da da2, List<b> list) {
        tp tp2 = null;
        for (tp tp3 : this.b(da2, list)) {
            if (tp2 != null && !(tp3.afp < tp2.afp)) continue;
            tp2 = tp3;
        }
        return tp2;
    }

    private List<tp> b(da da2, List<b> list) {
        ArrayList<tp> arrayList = new ArrayList<tp>();
        for (b b2 : list) {
            for (da da3 : this.n(b2)) {
                tp tp2 = this.a(da2, b2, da3);
                if (tp2 == null) continue;
                arrayList.add(tp2);
            }
        }
        return arrayList;
    }

    private tp a(da da2, b b2, da da3) {
        double d2 = ((Number)this.aex.xq()).doubleValue();
        ArrayList<b> arrayList = new ArrayList<b>();
        double d3 = 0.0;
        for (b b3 : this.b(da2, da3)) {
            if (this.a(da2, b3) > d2) {
                return null;
            }
            if (b3.equals(b2)) {
                arrayList.add(b2);
                return new tp(b2, arrayList, d3);
            }
            if (this.m(b3)) continue;
            Block block = aiv.u(b3);
            if (block instanceof BlockBed || block.b(Breaker.aHu.bkd, b3) < 0.0f) {
                return null;
            }
            arrayList.add(b3);
            d3 += (double)(1.0f / Math.max(block.a(Breaker.aHu.bki, Breaker.aHu.bkd, b3), 1.0E-4f));
        }
        return null;
    }

    private List<b> b(da da2, da da3) {
        double d2;
        double d3;
        double d4;
        int n2;
        int n3;
        ArrayList<b> arrayList = new ArrayList<b>();
        int n4 = bt.aI(da2.dDW);
        int n5 = bt.aI(da2.dDX);
        int n6 = bt.aI(da2.dDY);
        int n7 = bt.aI(da3.dDW);
        int n8 = bt.aI(da3.dDX);
        int n9 = bt.aI(da3.dDY);
        double d5 = da3.dDW - da2.dDW;
        double d6 = da3.dDX - da2.dDX;
        double d7 = da3.dDY - da2.dDY;
        int n10 = d5 > 0.0 ? 1 : (n3 = d5 < 0.0 ? -1 : 0);
        int n11 = d6 > 0.0 ? 1 : (n2 = d6 < 0.0 ? -1 : 0);
        int n12 = d7 > 0.0 ? 1 : (d7 < 0.0 ? -1 : 0);
        double d8 = n3 == 0 ? Double.MAX_VALUE : 1.0 / Math.abs(d5);
        double d9 = n2 == 0 ? Double.MAX_VALUE : 1.0 / Math.abs(d6);
        double d10 = d4 = n12 == 0 ? Double.MAX_VALUE : 1.0 / Math.abs(d7);
        double d11 = n3 == 0 ? Double.MAX_VALUE : (d3 = (n3 > 0 ? (double)(n4 + 1) - da2.dDW : da2.dDW - (double)n4) / Math.abs(d5));
        double d12 = n2 == 0 ? Double.MAX_VALUE : (d2 = (n2 > 0 ? (double)(n5 + 1) - da2.dDX : da2.dDX - (double)n5) / Math.abs(d6));
        double d13 = n12 == 0 ? Double.MAX_VALUE : (n12 > 0 ? (double)(n6 + 1) - da2.dDY : da2.dDY - (double)n6) / Math.abs(d7);
        arrayList.add(new b(n4, n5, n6));
        while ((n4 != n7 || n5 != n8 || n6 != n9) && arrayList.size() < 64) {
            if (d3 <= d2 && d3 <= d13) {
                n4 += n3;
                d3 += d8;
            } else if (d2 <= d13) {
                n5 += n2;
                d2 += d9;
            } else {
                n6 += n12;
                d13 += d4;
            }
            arrayList.add(new b(n4, n5, n6));
        }
        return arrayList;
    }

    private void kc() {
        double d2;
        if (aeO == null || ((Boolean)this.aeC.xq()).booleanValue()) {
            this.aeV = null;
            return;
        }
        da da2 = new da(Breaker.aHu.bki.gW, Breaker.aHu.bki.gX, Breaker.aHu.bki.gY);
        if (this.aeV == null || this.aeV.y(da2) < 0.25 || Breaker.aHu.bki.aUE - this.aeX < 5) {
            if (this.aeV == null) {
                this.aeV = da2;
            }
            return;
        }
        this.aeV = da2;
        this.aeX = Breaker.aHu.bki.aUE;
        b b2 = new b(aeO.getX(), aeO.getY(), aeO.getZ());
        tp tp2 = null;
        tp tp3 = null;
        for (tp tp4 : this.b(Breaker.aHu.bki.aQ(1.0f), this.kf())) {
            if (tp3 == null || tp4.afp < tp3.afp) {
                tp3 = tp4;
            }
            if (!tp4.afo.get(0).equals(b2) || tp2 != null && !(tp4.afp < tp2.afp)) continue;
            tp2 = tp4;
        }
        if (tp3 == null || tp3.afo.get(0).equals(b2)) {
            return;
        }
        if (tp2 != null && tp3.afp >= (tp2.afp - (d2 = (double)(Breaker.aHu.bjS.bGV / Math.max(aiv.u(b2).a(Breaker.aHu.bki, Breaker.aHu.bkd, b2), 1.0E-4f)))) * 0.9) {
            return;
        }
        Breaker.aHu.bjS.bGV = 0.0f;
        this.aeS = 0.0f;
        if (this.ji) {
            Breaker.aHu.aLB.ckU.az(false);
            this.ji = false;
        }
        aeO = null;
    }

    private void kd() {
        if (!((Boolean)this.aeE.xq()).booleanValue() || ((Boolean)this.aeC.xq()).booleanValue()) {
            this.aeU = null;
            return;
        }
        if (Breaker.aHu.bki.aUE - this.aeW < 10) {
            return;
        }
        this.aeW = Breaker.aHu.bki.aUE;
        this.aeU = this.ke();
    }

    private b ke() {
        double d2 = ((Number)this.aex.xq()).doubleValue();
        int n2 = (int)Math.ceil(d2) + 1;
        List<b> list = this.kf();
        if (list.isEmpty()) {
            return null;
        }
        b b2 = list.get(0);
        b b3 = null;
        double d3 = 0.0;
        double d4 = 0.0;
        for (int i2 = -n2; i2 <= n2; ++i2) {
            for (int i3 = -2; i3 <= 2; ++i3) {
                for (int i4 = -n2; i4 <= n2; ++i4) {
                    b b4 = b2.D(i2, i3, i4);
                    da da2 = new da((double)b4.xf() + 0.5, (float)b4.xg() + Breaker.aHu.bki.getEyeHeight(), (double)b4.xj() + 0.5);
                    boolean bl2 = false;
                    Object object = list.iterator();
                    while (object.hasNext()) {
                        b b5 = object.next();
                        if (!(this.a(da2, b5) <= d2)) continue;
                        bl2 = true;
                        break;
                    }
                    if (!bl2 || !this.l(b4) || (object = this.a(da2, list)) == null) continue;
                    double d5 = Breaker.aHu.bki.O((double)b4.xf() + 0.5, b4.xg(), (double)b4.xj() + 0.5);
                    if (b3 != null && !(((tp)object).afp < d3 - 0.001) && (!(Math.abs(((tp)object).afp - d3) <= 0.001) || !(d5 < d4))) continue;
                    b3 = b4;
                    d3 = ((tp)object).afp;
                    d4 = d5;
                }
            }
        }
        return b3;
    }

    private boolean l(b b2) {
        return this.m(b2) && this.m(b2.arJ()) && aiv.u(b2.arK()).a((w)Breaker.aHu.bkd, b2.arK(), Breaker.aHu.bkd.L(b2.arK())) != null;
    }

    private boolean m(b b2) {
        return aiv.u(b2).a((w)Breaker.aHu.bkd, b2, Breaker.aHu.bkd.L(b2)) == null;
    }

    private double a(da da2, b b2) {
        double d2 = Math.max((double)b2.xf() - da2.dDW, Math.max(0.0, da2.dDW - (double)(b2.xf() + 1)));
        double d3 = Math.max((double)b2.xg() - da2.dDX, Math.max(0.0, da2.dDX - (double)(b2.xg() + 1)));
        double d4 = Math.max((double)b2.xj() - da2.dDY, Math.max(0.0, da2.dDY - (double)(b2.xj() + 1)));
        return Math.sqrt(d2 * d2 + d3 * d3 + d4 * d4);
    }

    private List<b> kf() {
        ArrayList<b> arrayList = new ArrayList<b>();
        for (int i2 = -5; i2 <= 5; ++i2) {
            for (int i3 = -5; i3 <= 5; ++i3) {
                for (int i4 = -5; i4 <= 5; ++i4) {
                    if (!(aiv.q(i2, i3, i4) instanceof BlockBed)) continue;
                    arrayList.add(new b(Breaker.aHu.bki.gW + (double)i2, Breaker.aHu.bki.gX + (double)i3, Breaker.aHu.bki.gY + (double)i4));
                }
            }
        }
        return arrayList;
    }

    private da[] n(b b2) {
        return new da[]{new da((double)b2.xf() + 0.5, (double)b2.xg() + 0.5, (double)b2.xj() + 0.5), new da((double)b2.xf() + 0.1, (double)b2.xg() + 0.1, (double)b2.xj() + 0.1), new da((double)b2.xf() + 0.9, (double)b2.xg() + 0.1, (double)b2.xj() + 0.9), new da((double)b2.xf() + 0.1, (double)b2.xg() + 0.5, (double)b2.xj() + 0.9), new da((double)b2.xf() + 0.9, (double)b2.xg() + 0.5, (double)b2.xj() + 0.1)};
    }

    public List<Block> a(akp akp2) {
        ArrayList<Block> arrayList = new ArrayList<Block>();
        for (ao ao2 : ao.values()) {
            if (ao2 == ao.UP) continue;
            akp akp3 = akp2.e(new akp(ao2.aty().xf(), ao2.aty().xg(), ao2.aty().xj()));
            arrayList.add(aiv.c(akp3));
        }
        return arrayList;
    }

    public void o(b b2) {
        ev ev2 = new ev(Breaker.aHu.bki, Breaker.aHu.bki.bes, b2);
        Client.a.e().d(ev2);
    }

    public void kg() {
        boolean bl2 = (Boolean)this.aeM.xq();
        boolean bl3 = Breaker.aHu.bki.aO;
        if (!bl2) {
            Breaker.aHu.bki.aO = true;
        }
        b b2 = new b(aeO.getX(), aeO.getY(), aeO.getZ());
        switch (((Mode)this.aew.xq()).getName()) {
            case "Instant": {
                if (this.a(Breaker.aHu.bki.aQ(1.0f), b2) > this.ki()) break;
                this.jZ();
                this.o(b2);
                Breaker.aHu.bki.swingItem();
                ahu.m(new i(j.START_DESTROY_BLOCK, b2, ao.UP));
                Breaker.aHu.bki.swingItem();
                ahu.m(new i(j.STOP_DESTROY_BLOCK, b2, ao.UP));
                aeO = null;
                this.adA = 20;
                Breaker.aHu.bjS.d(b2, ao.DOWN);
                break;
            }
            case "Normal": {
                this.o(b2);
                this.jZ();
                Breaker.aHu.aLB.ckU.az(true);
                this.ji = true;
            }
        }
        Breaker.aHu.bki.aO = bl3;
    }

    public Vector2f kh() {
        da da2 = this.p(new b(aeO.getX(), aeO.getY(), aeO.getZ()));
        return ajj.d(new akp(da2.dDW, da2.dDX, da2.dDY));
    }

    private da p(b b2) {
        if (this.afa == null || !b2.equals(this.aeZ)) {
            net.minecraft.util.a a2 = aiv.u(b2).c(Breaker.aHu.bkd, b2);
            if (a2 == null) {
                a2 = new net.minecraft.util.a(b2, b2.D(1, 1, 1));
            }
            this.aeZ = b2;
            this.afa = new da((a2.dwX + a2.dxa) / 2.0 + (Math.random() - 0.5) * (a2.dxa - a2.dwX) * 0.4, (a2.dwY + a2.dxb) / 2.0 + (Math.random() - 0.5) * (a2.dxb - a2.dwY) * 0.4, (a2.dwZ + a2.dxc) / 2.0 + (Math.random() - 0.5) * (a2.dxc - a2.dwZ) * 0.4);
        }
        return this.afa;
    }

    private double ki() {
        return ((Number)this.aex.xq()).doubleValue() - Breaker.aHu.bki.getDistance(Breaker.aHu.bki.cvC, Breaker.aHu.bki.cvD, Breaker.aHu.bki.cvE);
    }

    private b kj() {
        return new b(aeO.getX(), aeO.getY(), aeO.getZ());
    }

    private double kk() {
        return (Boolean)this.aez.xq() != false ? ((Number)this.aex.xq()).doubleValue() + 2.5 : ((Number)this.aex.xq()).doubleValue();
    }

    static {
        aeR = false;
    }
}

