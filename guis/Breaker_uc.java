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
import hackclient.rise.bs;
import hackclient.rise.cb;
import hackclient.rise.ev;
import hackclient.rise.fe;
import hackclient.rise.fs;
import hackclient.rise.gh;
import java.util.ArrayList;
import java.util.List;
import net.minecraft.block.Block;
import net.minecraft.block.BlockAir;
import net.minecraft.block.BlockBed;
import net.minecraft.block.BlockLiquid;
import net.minecraft.client.renderer.GlStateManager;
import net.minecraft.network.aj;
import net.minecraft.network.play.client.i;
import net.minecraft.network.play.client.j;
import net.minecraft.network.play.server.t;
import net.minecraft.util.a;
import net.minecraft.util.ao;
import net.minecraft.util.b;
import net.minecraft.util.ce;
import net.minecraft.util.cf;
import net.minecraft.util.da;
import net.minecraft.world.w;
import org.lwjgl.opengl.GL11;
import rise.Client;
import rise.event.EventLink;
import rise.event.Listener;
import rise.event.impl.PacketReceiveEvent;
import rise.event.impl.PreUpdateEvent;
import rise.event.impl.Render3DEvent;
import rise.module.Category;
import rise.module.Mode;
import rise.module.Module;
import rise.module.ModuleInfo;
import rise.util.math.Vector2f;
import rise.value.BooleanValue;
import rise.value.ModeValue;

@ModuleInfo(aliases={"module.player.breaker.name"}, description="module.player.breaker.description", category=Category.PLAYER)
public class Breaker_uc
extends Module {
    public final ModeValue ahi = new ModeValue("Mode", this).a(new Mode[]{new ale("Normal")}).a(new Mode[]{new ale("Instant")}).cr("Normal");
    public final BooleanValue ahj = new BooleanValue("Bed", (Module)this, (Boolean)true);
    public final BooleanValue ahk = new BooleanValue("Keep Break Progress When Out Of Range", (Module)this, (Boolean)true);
    public final BooleanValue ahl = new BooleanValue("Cancel velocity whilst breaking, so you don't slow down in air", (Module)this, (Boolean)true);
    public final BooleanValue ahm = new BooleanValue("Through Walls", (Module)this, (Boolean)true);
    private final BooleanValue ahn = new BooleanValue("Empty Surrounding", (Module)this, (Boolean)false, () -> (Boolean)this.ahm.xq() == false);
    public final BooleanValue aho = new BooleanValue("Rotate", (Module)this, (Boolean)true);
    public final BooleanValue ahp = new BooleanValue("Only Rotate at Start and Stop", (Module)this, (Boolean)true);
    public final BooleanValue ahq = new BooleanValue("Whitelist Own Bed", (Module)this, (Boolean)true);
    public final BooleanValue ahr = new BooleanValue("Slow Down In Air", (Module)this, (Boolean)true);
    private final ala<cb> ahs = new ala("Movement Correction", this);
    private akp aeO;
    private akp aeP;
    private akp aeQ;
    private int adA;
    private boolean ji;
    private float aeS;
    private afq aeT = new afq(afr.aJz, 50L);
    @EventLink
    public final Listener<Render3DEvent> aht = render3DEvent -> {
        if (this.aeO == null) {
            return;
        }
        akq akq2 = new akq((int)Math.floor(this.aeO.getX()), (int)Math.floor(this.aeO.getY()), (int)Math.floor(this.aeO.getZ()));
        this.aeT.S(this.aeS);
        this.b(gh.BLOOM).c(() -> {
            GlStateManager.KH();
            GlStateManager.Ki();
            GlStateManager.uk();
            GlStateManager.KA();
            GlStateManager.Km();
            GL11.glDepthMask(false);
            ajf.e(this.sj().sk());
            ajf.g(new a(akq2.xf(), akq2.xg(), akq2.xj(), akq2.xf() + 1, (double)akq2.xg() + 1.0 * this.aeT.tp(), akq2.xj() + 1));
            GlStateManager.Kz();
            GlStateManager.Kl();
            GlStateManager.ul();
            GL11.glDepthMask(true);
            GlStateManager.Kj();
            GlStateManager.KI();
            GlStateManager.KJ();
        });
    };
    @EventLink(cH=4)
    public final Listener<PacketReceiveEvent> ahu = packetReceiveEvent -> {
        t t2;
        if (!((Boolean)this.ahl.xq()).booleanValue() || this.aeO == null) {
            return;
        }
        aj<?> aj2 = packetReceiveEvent.ds();
        if (aj2 instanceof t && (t2 = (t)aj2).getEntityID() == Breaker_uc.aHu.bki.getEntityId()) {
            packetReceiveEvent.cF();
            t2.dgi = 0;
            t2.dgh = 0;
            t2.dgj = 0;
        }
    };
    @EventLink(cH=4)
    public final Listener<ev> ahv = ev2 -> {
        this.aeS = Breaker_uc.aHu.bjS.bGV;
        afs.b("Updated Damage", new Object[0]);
        afs.b(ev2.dh(), new Object[0]);
        afs.b(this.aeO.getX() + ", " + this.aeO.getY() + ", " + this.aeO.getZ(), new Object[0]);
    };
    @EventLink(cH=4)
    public final Listener<PreUpdateEvent> ahw = preUpdateEvent -> {
        --this.adA;
        if (this.adA > 0) {
            return;
        }
        if (Breaker_uc.aHu.bjS.bGV == 0.0f || Breaker_uc.aHu.bjS.bGV >= 1.0f) {
            this.aeS = 0.0f;
        }
        if (this.aeO == null || Breaker_uc.aHu.bki.getDistance(this.aeO.getX(), this.aeO.getY(), this.aeO.getZ()) > 4.0 || aiv.p(this.aeO.getX(), this.aeO.getY(), this.aeO.getZ()) instanceof BlockAir) {
            this.jY();
            if (this.ji) {
                Breaker_uc.aHu.aLB.ckU.az(false);
                this.ji = false;
            }
            if (this.aeO == null) {
                return;
            }
        }
        this.kg();
    };
    @EventLink
    public final Listener<fs> ahx = fs2 -> {
        if (this.aeO == null) {
            return;
        }
        ce ce2 = this.kI();
        if (!this.e(ce2)) {
            afs.b("Not Target", new Object[0]);
            return;
        }
        fs2.a(ce2);
    };
    @EventLink
    public final Listener<fe> ahy = fe2 -> {
        double d2 = Breaker_uc.aHu.bki.getDistance(fe2.getPosX(), fe2.getPosY(), fe2.getPosZ());
        if (d2 > 40.0) {
            this.aeQ = new akp(fe2.getPosX(), fe2.getPosY(), fe2.getPosZ());
        }
    };

    public Breaker_uc() {
        for (cb cb2 : cb.values()) {
            this.ahs.a((cb[])new cb[]{cb2});
        }
        this.ahs.p(cb.OFF);
    }

    @Override
    public void onEnable() {
        this.aeO = null;
        this.aeS = 0.0f;
        this.adA = 0;
        this.ji = false;
        this.aeP = null;
    }

    @Override
    public void onDisable() {
        this.aeO = null;
        if (this.ji) {
            Breaker_uc.aHu.aLB.ckU.az(false);
            this.ji = false;
        }
    }

    public void jY() {
        if (this.aeO != null && !(aiv.p(this.aeO.x, this.aeO.y, this.aeO.z) instanceof BlockAir) && !(Breaker_uc.aHu.bki.getDistance(this.aeO.x, this.aeO.y - (double)Breaker_uc.aHu.bki.getEyeHeight(), this.aeO.z) > 4.5)) {
            return;
        }
        if (this.aeP != null && !((Boolean)this.ahk.xq()).booleanValue()) {
            Breaker_uc.aHu.bjS.bGV = 0.0f;
        }
        this.aeP = this.aeO;
        this.aeO = this.ka();
    }

    public void jZ() {
        b b2 = new b(Math.floor(this.aeO.getX()), Math.floor(this.aeO.getY()), Math.floor(this.aeO.getZ()));
        float f2 = aiv.u(b2).a(Breaker_uc.aHu.bki, Breaker_uc.aHu.bkd, b2);
        if (((Boolean)this.ahp.xq()).booleanValue() && Breaker_uc.aHu.bjS.bGV != 0.0f && !((double)Breaker_uc.aHu.bjS.bGV >= (double)(1.0f - f2) - 0.001)) {
            return;
        }
        if (!((Boolean)this.aho.xq()).booleanValue()) {
            return;
        }
        bs.a(this.kh(), 10.0, (cb)((Object)this.ahs.xq()));
    }

    public Vector2f kh() {
        return ajj.d(new akp(Math.floor(this.aeO.getX()) + 0.5 + (Math.random() - 0.5) / 4.0, Math.floor(this.aeO.getY()) + 0.1, Math.floor(this.aeO.getZ()) + 0.5 + (Math.random() - 0.5) / 4.0));
    }

    public akp ka() {
        if (this.aeQ != null && Breaker_uc.aHu.bki.O(this.aeQ.getX(), this.aeQ.getY(), this.aeQ.getZ()) < 1225.0 && ((Boolean)this.ahq.xq()).booleanValue()) {
            return null;
        }
        int n2 = 0;
        for (int i2 = -5; i2 <= 5; ++i2) {
            for (int i3 = -5; i3 <= 5; ++i3) {
                for (int i4 = -5; i4 <= 5; ++i4) {
                    ce ce2;
                    Block block2 = aiv.q(i2, i3, i4);
                    akp akp2 = new akp(Breaker_uc.aHu.bki.gW + (double)i2, Breaker_uc.aHu.bki.gX + (double)i3, Breaker_uc.aHu.bki.gY + (double)i4);
                    if (!(block2 instanceof BlockBed) || ++n2 <= 1 || (ce2 = aep.c(ajj.d(akp2), 4.5)) == null || ce2.dei.x(new da(Breaker_uc.aHu.bki.gW, Breaker_uc.aHu.bki.gX - (double)Breaker_uc.aHu.bki.getEyeHeight(), Breaker_uc.aHu.bki.gY)) > 4.5) continue;
                    if (!((Boolean)this.ahm.xq()).booleanValue()) {
                        var8_8 = ce2.dh();
                        if (!((b)var8_8).h(akp2)) {
                            continue;
                        }
                    } else if (((Boolean)this.ahn.xq()).booleanValue()) {
                        var8_8 = akp2;
                        double d2 = Double.MAX_VALUE;
                        boolean bl2 = false;
                        for (int i5 = -4; i5 <= 4; ++i5) {
                            for (int i6 = 0; i6 <= 1; ++i6) {
                                for (int i7 = -4; i7 <= 4; ++i7) {
                                    double d3;
                                    Block block3 = aiv.p(akp2.getX() + (double)i5, akp2.getY() + (double)i6, akp2.getZ() + (double)i7);
                                    if (block3 instanceof BlockBed || bl2 || Breaker_uc.aHu.bki.getDistance(akp2.getX() + (double)i5, akp2.getY() + (double)i6, akp2.getZ()) + (double)i7 > 4.5 || this.a(akp2.x(i5, i6, i7)).stream().noneMatch(block -> block instanceof BlockBed)) continue;
                                    if (block3 instanceof BlockAir || block3 instanceof BlockLiquid) {
                                        bl2 = true;
                                        continue;
                                    }
                                    if (Breaker_uc.aHu.bki.getDistance(akp2.getX() + (double)i5, akp2.getY() + (double)i6 - (double)Breaker_uc.aHu.bki.getEyeHeight(), akp2.getZ() + (double)i7) > 4.5 || !((d3 = (double)block3.xZ()) < d2)) continue;
                                    d2 = d3;
                                    var8_8 = akp2.x(i5, i6, i7);
                                }
                            }
                        }
                        if (!bl2) {
                            if (((akp)var8_8).equals(akp2)) {
                                return null;
                            }
                            return var8_8;
                        }
                    }
                    return akp2;
                }
            }
        }
        return null;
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
        ev ev2 = new ev(Breaker_uc.aHu.bki, Breaker_uc.aHu.bki.bes, b2);
        Client.a.e().d(ev2);
    }

    public void kg() {
        boolean bl2 = (Boolean)this.ahr.xq();
        boolean bl3 = Breaker_uc.aHu.bki.aO;
        if (!bl2) {
            Breaker_uc.aHu.bki.aO = true;
        }
        b b2 = new b(this.aeO.getX(), this.aeO.getY(), this.aeO.getZ());
        Breaker_uc.aHu.bkA = this.kI();
        Breaker_uc.aHu.bjS.bGV = this.aeS;
        switch (((Mode)this.ahi.xq()).getName()) {
            case "Instant": {
                this.jZ();
                this.o(b2);
                Breaker_uc.aHu.bki.swingItem();
                hackclient.rise.ahu.m(new i(j.START_DESTROY_BLOCK, b2, ao.UP));
                Breaker_uc.aHu.bki.swingItem();
                hackclient.rise.ahu.m(new i(j.STOP_DESTROY_BLOCK, b2, ao.UP));
                this.aeO = null;
                this.adA = 20;
                Breaker_uc.aHu.bjS.d(b2, ao.DOWN);
                break;
            }
            case "Normal": {
                this.o(b2);
                this.jZ();
                Breaker_uc.aHu.aLB.ckU.az(true);
                this.ji = true;
            }
        }
        Breaker_uc.aHu.bki.aO = bl3;
    }

    private ce kI() {
        ce ce2 = this.g(bs.fk);
        if (!this.e(ce2)) {
            ce2 = this.g(this.kh());
        }
        if (!this.e(ce2)) {
            ce2 = new ce(new da(this.aeO.getX() + Math.random(), this.aeO.getY() + 1.0, this.aeO.getZ() + Math.random()), ao.UP, new b(this.aeO.getX(), this.aeO.getY(), this.aeO.getZ()));
        }
        return ce2;
    }

    private boolean e(ce ce2) {
        return ce2 != null && ce2.dCK == cf.BLOCK && ce2.dh().h(new akp(this.aeO.getX(), this.aeO.getY(), this.aeO.getZ()));
    }

    private ce g(Vector2f vector2f) {
        Block block = aiv.c(this.aeO);
        a a2 = block.a((w)Breaker_uc.aHu.bkd, new b(this.aeO.getX(), this.aeO.getY(), this.aeO.getZ()), block.yz());
        da da2 = Breaker_uc.aHu.bki.aQ(1.0f);
        da da3 = Breaker_uc.aHu.bki.t(vector2f.getY(), vector2f.getX());
        double d2 = 4.5;
        da da4 = da2.an(da3.dDW * 4.5, da3.dDX * 4.5, da3.dDY * 4.5);
        ce ce2 = a2.c(da2, da4);
        if (ce2 != null) {
            ce2.a(new b(this.aeO.getX(), this.aeO.getY(), this.aeO.getZ()));
        }
        return ce2;
    }
}

