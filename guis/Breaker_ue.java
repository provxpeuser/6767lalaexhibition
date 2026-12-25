/*
 * Decompiled with CFR 0.152.
 * 
 * Could not load the following classes:
 *  lombok.Generated
 */
package rise.module.impl.player;

import hackclient.rise.ahu;
import hackclient.rise.aiv;
import hackclient.rise.aiy;
import hackclient.rise.ajf;
import hackclient.rise.ajj;
import hackclient.rise.ale;
import hackclient.rise.bs;
import hackclient.rise.bu;
import hackclient.rise.cb;
import hackclient.rise.cg;
import hackclient.rise.fe;
import hackclient.rise.fh;
import java.awt.Color;
import java.util.ArrayList;
import lombok.Generated;
import net.minecraft.block.Block;
import net.minecraft.block.BlockAir;
import net.minecraft.block.BlockBed;
import net.minecraft.client.entity.c;
import net.minecraft.client.gui.cz;
import net.minecraft.client.renderer.entity.RenderManager;
import net.minecraft.network.play.client.i;
import net.minecraft.network.play.client.j;
import net.minecraft.network.play.client.l;
import net.minecraft.util.ao;
import net.minecraft.util.b;
import net.minecraft.util.cf;
import net.minecraft.util.da;
import net.minecraft.util.db;
import org.lwjgl.opengl.GL11;
import rise.event.EventLink;
import rise.event.Listener;
import rise.event.impl.AttackEvent;
import rise.event.impl.PreUpdateEvent;
import rise.event.impl.Render2DEvent;
import rise.event.impl.Render3DEvent;
import rise.module.Category;
import rise.module.Mode;
import rise.module.Module;
import rise.module.ModuleInfo;
import rise.module.impl.player.Scaffold;
import rise.util.math.Vector2f;
import rise.value.BooleanValue;
import rise.value.ModeValue;
import rise.value.NumberValue;

@ModuleInfo(aliases={"module.player.breaker.name"}, description="module.player.breaker.description", category=Category.PLAYER)
public class Breaker_ue
extends Module {
    public final ModeValue ahA = new ModeValue("Mode", this).a(new Mode[]{new ale("Through Walls")}).a(new Mode[]{new ale("Surroundings")}).cr("Through Walls");
    private final NumberValue ahB = new NumberValue("Range", this, (Number)4, (Number)1, (Number)5, (Number)0.1);
    public final BooleanValue ahC = new BooleanValue("Rotate", (Module)this, (Boolean)true);
    public final BooleanValue ahD = new BooleanValue("Movement Correction", (Module)this, (Boolean)false);
    public final BooleanValue ahE = new BooleanValue("Whitelist Friendly Bed", (Module)this, (Boolean)false);
    public final BooleanValue ahF = new BooleanValue("Aura Check", (Module)this, (Boolean)false);
    private final NumberValue ahG = new NumberValue("FastBreak", this, (Number)0, (Number)0, (Number)1, (Number)0.1);
    private final NumberValue ahH = new NumberValue("FastBreak bed", this, (Number)0, (Number)0, (Number)1, (Number)0.1);
    private final NumberValue ahI = new NumberValue("Air Multiplier", this, (Number)1, (Number)0, (Number)3, (Number)0.1);
    private float ahJ;
    private float ahK;
    private int BX;
    private boolean ahL = true;
    private int ahM;
    private int adA;
    private int ahN;
    private da ahO;
    private b ahP;
    private b ahQ;
    boolean ahR = false;
    @EventLink(cH=4)
    public final Listener<fh> ahS = fh2 -> {
        this.ahL = true;
    };
    @EventLink(cH=4)
    public final Listener<fe> ahT = fe2 -> {
        if (Breaker_ue.aHu.bki.getDistance(fe2.getPosX(), fe2.getPosY(), fe2.getPosZ()) > 30.0) {
            if (this.ahL) {
                this.ahL = false;
                cg.e("Breaker", "Whitelisted bed");
            }
            this.ahO = new da(fe2.getPosX(), fe2.getPosY(), fe2.getPosZ());
        }
    };
    @EventLink(cH=4)
    public final Listener<PreUpdateEvent> ahU = preUpdateEvent -> {
        Object object2;
        int n2;
        int n3;
        Scaffold scaffold = this.e(Scaffold.class);
        if (scaffold == null || scaffold.isEnabled()) {
            return;
        }
        c c2 = Breaker_ue.aHu.bki;
        ++this.BX;
        --this.adA;
        if (this.adA > 0 || ((Boolean)this.ahE.xq()).booleanValue() && this.ahO != null && c2.O(this.ahO.dDW, this.ahO.dDX, this.ahO.dDY) < 1500.0) {
            return;
        }
        boolean bl2 = false;
        int n4 = 0;
        int n5 = 0;
        int n6 = 0;
        for (int i2 = -((Number)this.ahB.xq()).intValue() + 1; i2 <= ((Number)this.ahB.xq()).intValue() + 1; ++i2) {
            for (n3 = -((Number)this.ahB.xq()).intValue() + 1; n3 <= ((Number)this.ahB.xq()).intValue() + 1; ++n3) {
                for (n2 = -((Number)this.ahB.xq()).intValue() + 1; n2 <= ((Number)this.ahB.xq()).intValue() + 1; ++n2) {
                    object2 = aiv.q(i2, n3, n2);
                    if (!(object2 instanceof BlockBed)) continue;
                    bl2 = true;
                    n4 = i2;
                    n5 = n3;
                    n6 = n2;
                    b object3 = new b(c2.gW + (double)i2, c2.gX + (double)n3, c2.gY + (double)n2);
                    if (!(this.ahK <= 0.0f)) continue;
                    if (this.ahP != null) {
                        if (!(object3.i(Breaker_ue.aHu.bki.yY()) < this.ahP.i(Breaker_ue.aHu.bki.yY()))) continue;
                        this.ahP = object3;
                        continue;
                    }
                    this.ahP = object3;
                }
            }
        }
        ArrayList<b> arrayList = new ArrayList<b>();
        if (bl2) {
            this.ahR = true;
            n3 = 0;
            arrayList.add(new b(n4 + 1, n5, n6));
            arrayList.add(new b(n4 - 1, n5, n6));
            arrayList.add(new b(n4, n5, n6 + 1));
            arrayList.add(new b(n4, n5, n6 - 1));
            arrayList.add(new b(n4, n5 + 1, n6));
            for (n2 = 0; n2 < arrayList.size(); ++n2) {
                object2 = (b)arrayList.get(n2);
                Block block = aiv.q(((db)object2).xf(), ((db)object2).xg(), ((db)object2).xj());
                if (!(block instanceof BlockBed)) continue;
                arrayList.remove(n2);
                arrayList.add(new b(((db)object2).xf() + 1, ((db)object2).xg(), ((db)object2).xj()));
                arrayList.add(new b(((db)object2).xf() - 1, ((db)object2).xg(), ((db)object2).xj()));
                arrayList.add(new b(((db)object2).xf(), ((db)object2).xg(), ((db)object2).xj() + 1));
                arrayList.add(new b(((db)object2).xf(), ((db)object2).xg(), ((db)object2).xj() - 1));
                arrayList.add(new b(((db)object2).xf(), ((db)object2).xg() + 1, ((db)object2).xj()));
                break;
            }
            for (n2 = 0; n2 < arrayList.size(); ++n2) {
                object2 = (b)arrayList.get(n2);
                Block block = aiv.q(((db)object2).xf(), ((db)object2).xg(), ((db)object2).xj());
                if (!(block instanceof BlockAir)) continue;
                ++n3;
            }
            if (n3 > 0 || !((Mode)this.ahA.xq()).getName().equals("Surroundings")) {
                this.ahQ = this.ahP;
            } else {
                Block block;
                float f2 = 1.0E8f;
                for (b b2 : arrayList) {
                    block = aiv.q(b2.xf(), b2.xg(), b2.xj());
                    if (!(block.xZ() < f2) || block instanceof BlockBed) continue;
                    f2 = block.xZ();
                    if (!(this.ahK <= 0.0f)) continue;
                    this.ahQ = new b(c2.gW + (double)b2.xf(), c2.gX + (double)b2.xg(), c2.gY + (double)b2.xj());
                }
                for (int i3 = 0; i3 < arrayList.size(); ++i3) {
                    b b3 = (b)arrayList.get(i3);
                    block = aiv.q(b3.xf(), b3.xg(), b3.xj());
                    if (f2 != block.xZ() || !(b3.e(c2.yY()).j(c2.yY()) < this.ahQ.j(c2.yY())) || !(this.ahK <= 0.0f)) continue;
                    this.ahQ = new b(c2.gW + (double)b3.xf(), c2.gX + (double)b3.xg(), c2.gY + (double)b3.xj());
                }
            }
            if (this.ahQ.j(c2.yY()) <= (double)((Number)this.ahB.xq()).floatValue()) {
                int n7;
                if (((Boolean)this.ahC.xq()).booleanValue()) {
                    this.q(this.ahQ);
                }
                if ((n7 = aiy.v(this.ahQ)) != -1) {
                    ahu.m(new l(n7));
                }
                if (n7 != -1) {
                    this.ahJ = aiy.a(c2, Breaker_ue.aHu.bkd, this.ahQ, n7);
                } else {
                    net.minecraft.client.multiplayer.j j2 = Breaker_ue.aHu.bkd;
                    this.d(bu.class);
                    this.ahJ = aiy.a(c2, j2, this.ahQ, bu.bQ());
                }
                if (!Breaker_ue.aHu.bki.aO) {
                    this.ahJ *= ((Number)this.ahI.xq()).floatValue();
                }
                if (this.ahK == 0.0f) {
                    ahu.m(new i(j.START_DESTROY_BLOCK, this.ahQ, ao.DOWN));
                }
                Breaker_ue.aHu.bki.swingItem();
                this.ahK += this.ahJ;
                Breaker_ue.aHu.bkd.b(c2.getEntityId(), this.ahQ, (int)(this.ahK * 10.0f - 1.0f));
                float f2 = aiv.q(this.ahQ.xf(), this.ahQ.xg(), this.ahQ.xj()) instanceof BlockBed ? 1.0f - ((Number)this.ahH.xq()).floatValue() : 1.0f - ((Number)this.ahG.xq()).floatValue();
                if (this.ahK >= f2) {
                    this.ahK = 0.0f;
                    ahu.m(new i(j.STOP_DESTROY_BLOCK, this.ahQ, ao.DOWN));
                    Breaker_ue.aHu.bjS.d(this.ahQ, ao.UP);
                }
                if (n7 != -1) {
                    this.d(bu.class);
                    ahu.m(new l(bu.bQ()));
                }
            }
        } else {
            if (this.ahR) {
                this.ahK = 0.0f;
            }
            this.ahR = false;
        }
        Breaker_ue.aHu.bjS.bGV = this.ahK;
    };
    @EventLink
    public final Listener<AttackEvent> ahV = attackEvent -> {
        if (((Boolean)this.ahE.xq()).booleanValue()) {
            this.BX = 0;
        } else if (this.BX < 10) {
            ++this.BX;
        }
        this.ahR = this.BX < 10;
    };
    @EventLink
    public final Listener<Render2DEvent> ahW = render2DEvent -> {
        if (this.ahR) {
            cz cz2 = render2DEvent.dz();
            double d2 = (double)cz2.getScaledHeight() * 0.8;
            ajf.a((double)(((float)cz2.getScaledWidth() - Breaker_ue.aHu.bjS.bGV * 100.0f) / 2.0f), d2, (double)(Breaker_ue.aHu.bjS.bGV * 100.0f), 10.0, 4.0, this.sj().sk(), this.sj().sl(), true);
            ajf.e(Color.WHITE);
        }
    };
    @EventLink
    public final Listener<Render3DEvent> ahX = render3DEvent -> {
        if (this.ahR) {
            try {
                double d2 = this.ahQ.xf();
                aHu.Cr();
                double d3 = d2 - RenderManager.bYY;
                double d4 = this.ahQ.xg();
                aHu.Cr();
                double d5 = d4 - RenderManager.bYZ;
                double d6 = this.ahQ.xj();
                aHu.Cr();
                double d7 = d6 - RenderManager.bZa;
                double d8 = d3 + 1.0;
                double d9 = d5 + 1.0;
                double d10 = d7 + 1.0;
                this.a(d3, d5, d7, d8, d9, d10);
            }
            catch (NullPointerException nullPointerException) {
                // empty catch block
            }
        }
    };

    @Override
    public void onDisable() {
        Breaker_ue.aHu.bjS.bGV = 0.0f;
    }

    @Override
    public void onEnable() {
        this.ahJ = 0.0f;
        this.ahK = 0.0f;
    }

    private void a(double d2, double d3, double d4, double d5, double d6, double d7) {
        GL11.glPushMatrix();
        GL11.glDisable(3553);
        GL11.glEnable(2848);
        GL11.glLineWidth(2.0f);
        GL11.glBegin(1);
        if (this.ahP == this.ahQ) {
            GL11.glColor3f(255.0f, 0.0f, 0.0f);
        } else {
            GL11.glColor3f(255.0f, 255.0f, 255.0f);
        }
        GL11.glVertex3d(d2, d3, d4);
        GL11.glVertex3d(d5, d3, d4);
        GL11.glVertex3d(d5, d3, d4);
        GL11.glVertex3d(d5, d6, d4);
        GL11.glVertex3d(d5, d6, d4);
        GL11.glVertex3d(d2, d6, d4);
        GL11.glVertex3d(d2, d6, d4);
        GL11.glVertex3d(d2, d3, d4);
        GL11.glVertex3d(d2, d3, d4);
        GL11.glVertex3d(d2, d3, d7);
        GL11.glVertex3d(d5, d3, d4);
        GL11.glVertex3d(d5, d3, d7);
        GL11.glVertex3d(d5, d6, d4);
        GL11.glVertex3d(d5, d6, d7);
        GL11.glVertex3d(d2, d6, d4);
        GL11.glVertex3d(d2, d6, d7);
        GL11.glVertex3d(d2, d3, d7);
        GL11.glVertex3d(d5, d3, d7);
        GL11.glVertex3d(d5, d3, d7);
        GL11.glVertex3d(d5, d6, d7);
        GL11.glVertex3d(d5, d6, d7);
        GL11.glVertex3d(d2, d6, d7);
        GL11.glVertex3d(d2, d6, d7);
        GL11.glVertex3d(d2, d3, d7);
        GL11.glEnd();
        GL11.glEnable(3553);
        GL11.glDisable(2848);
        GL11.glPopMatrix();
    }

    public void q(b b2) {
        if (!((Boolean)this.ahC.xq()).booleanValue()) {
            return;
        }
        Vector2f vector2f = ajj.w(b2);
        bs.a(vector2f, 10.0, (Boolean)this.ahD.xq() != false ? cb.NORMAL : cb.OFF);
        Breaker_ue.aHu.bkA.a(b2);
        Breaker_ue.aHu.bkA.dCL = ao.UP;
        Breaker_ue.aHu.bkA.dei = new da(Math.random(), 1.0, Math.random());
        Breaker_ue.aHu.bkA.dCK = cf.BLOCK;
    }

    @Generated
    public boolean kJ() {
        return this.ahR;
    }
}

