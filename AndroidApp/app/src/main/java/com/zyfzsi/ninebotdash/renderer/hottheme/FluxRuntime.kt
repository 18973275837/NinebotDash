// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.renderer.hottheme

import com.zyfzsi.ninebotdash.core.telemetry.TelemetrySnapshot
import com.zyfzsi.ninebotdash.renderer.*
import com.zyfzsi.ninebotdash.renderer.generated.*

class FluxModuleInstance internal constructor(
    val program: FluxProgram,
    val globals: Array<FluxValue>,
    internal val structFieldLookup: List<Map<String, Int>>
)

/**
 * Thin [DashCanvas] proxy enforcing per-frame draw-call caps, balanced `save()`/`restore()` depth,
 * and isolated `__hot__/<installId>/<spriteName>` sprite namespace rewriting.
 */
class ScopedHotDashCanvas(
    private val base: DashCanvas,
    private val installId: String,
    private val maxDrawCalls: Int = FluxRuntime.MAX_DRAW_CALLS_PER_FRAME
) : DashCanvas {
    var drawCallCount: Int = 0
        private set
    var saveDepth: Int = 0
        private set
    var hitDrawLimit: Boolean = false
        private set

    override val screen: DashScreenProfile
        get() = base.screen

    override val hasCustomWallpaper: Boolean
        get() = base.hasCustomWallpaper

    private fun recordDrawCall(): Boolean {
        drawCallCount++
        if (drawCallCount > maxDrawCalls) {
            hitDrawLimit = true
            return false
        }
        return true
    }

    fun unwindRemainingSaves() {
        while (saveDepth > 0) {
            base.restore()
            saveDepth--
        }
    }

    override fun save() { saveDepth++; base.save() }
    override fun restore() { if (saveDepth > 0) { saveDepth--; base.restore() } }
    override fun translate(dx: Double, dy: Double) = base.translate(dx, dy)
    override fun scale(sx: Double, sy: Double) = base.scale(sx, sy)
    override fun clipRect(rect: DashRect) = base.clipRect(rect)
    override fun clipPath(path: DashPath, evenOdd: Boolean) = base.clipPath(path, evenOdd)
    override fun clipStrokedPath(path: DashPath, lineWidth: Double, cap: DashLineCap, join: DashLineJoin) =
        base.clipStrokedPath(path, lineWidth, cap, join)
    override fun clipOutKeepouts() = base.clipOutKeepouts()
    override fun clipOutNinebotKeepouts() = base.clipOutNinebotKeepouts()
    override fun setShadow(blur: Double, color: DashColor) = base.setShadow(blur, color)
    override fun clearShadow() = base.clearShadow()
    override fun setFontDesign(design: DashFontDesign) = base.setFontDesign(design)

    override fun fillRect(rect: DashRect, color: DashColor) { if (recordDrawCall()) base.fillRect(rect, color) }
    override fun fillPath(path: DashPath, color: DashColor) { if (recordDrawCall()) base.fillPath(path, color) }
    override fun strokePath(path: DashPath, color: DashColor, lineWidth: Double, cap: DashLineCap, join: DashLineJoin, dash: List<Double>?) {
        if (recordDrawCall()) base.strokePath(path, color, lineWidth, cap, join, dash)
    }
    override fun fillCircle(cx: Double, cy: Double, radius: Double, color: DashColor) { if (recordDrawCall()) base.fillCircle(cx, cy, radius, color) }
    override fun drawLine(x1: Double, y1: Double, x2: Double, y2: Double, color: DashColor, width: Double, cap: DashLineCap) {
        if (recordDrawCall()) base.drawLine(x1, y1, x2, y2, color, width, cap)
    }
    override fun drawArc(cx: Double, cy: Double, radius: Double, startDeg: Double, endDeg: Double, color: DashColor, lineWidth: Double, cap: DashLineCap) {
        if (recordDrawCall()) base.drawArc(cx, cy, radius, startDeg, endDeg, color, lineWidth, cap)
    }
    override fun drawPill(rect: DashRect, fill: DashColor, stroke: DashColor, radius: Double) { if (recordDrawCall()) base.drawPill(rect, fill, stroke, radius) }
    override fun drawSolidCard(rect: DashRect, fill: DashColor, stroke: DashColor, radius: Double) { if (recordDrawCall()) base.drawSolidCard(rect, fill, stroke, radius) }
    override fun drawGlassCard(rect: DashRect) { if (recordDrawCall()) base.drawGlassCard(rect) }
    override fun fillLinearGradient(rect: DashRect, x1: Double, y1: Double, x2: Double, y2: Double, colors: List<DashColor>, locations: List<Double>?) {
        if (recordDrawCall()) base.fillLinearGradient(rect, x1, y1, x2, y2, colors, locations)
    }
    override fun drawRadialGlow(cx: Double, cy: Double, radius: Double, innerColor: DashColor, outerColor: DashColor) {
        if (recordDrawCall()) base.drawRadialGlow(cx, cy, radius, innerColor, outerColor)
    }
    override fun drawRadialGradient(cx: Double, cy: Double, radius: Double, colors: List<DashColor>, locations: List<Double>) {
        if (recordDrawCall()) base.drawRadialGradient(cx, cy, radius, colors, locations)
    }
    override fun drawText(
        text: String, x: Double, y: Double, size: Double, weight: DashFontWeight, color: DashColor,
        align: DashTextAlign, monoDigits: Boolean, glowColor: DashColor?, skew: Double, kern: Double,
        strokeColor: DashColor?, strokeWidthPercent: Double
    ) {
        if (recordDrawCall()) base.drawText(text, x, y, size, weight, color, align, monoDigits, glowColor, skew, kern, strokeColor, strokeWidthPercent)
    }
    override fun drawGradientText(
        text: String, x: Double, y: Double, size: Double, colors: List<DashColor>, glowColor: DashColor,
        skew: Double, align: DashTextAlign, kern: Double, horizontal: Boolean
    ) {
        if (recordDrawCall()) base.drawGradientText(text, x, y, size, colors, glowColor, skew, align, kern, horizontal)
    }
    override fun drawImage(
        name: String, cx: Double, cy: Double, width: Double, height: Double,
        anchorX: Double, anchorY: Double, rotationDeg: Double, scaleX: Double, scaleY: Double, alpha: Double, additive: Boolean
    ) {
        if (!recordDrawCall()) return
        val scopedName = if (name == "__nav_map_backdrop" || installId.isEmpty()) name else "__hot__/$installId/$name"
        base.drawImage(scopedName, cx, cy, width, height, anchorX, anchorY, rotationDeg, scaleX, scaleY, alpha, additive)
    }
    override fun drawCustomWallpaper(rect: DashRect) { if (recordDrawCall()) base.drawCustomWallpaper(rect) }
}

object FluxRuntime {
    const val MODULE_INIT_INSTRUCTION_LIMIT = 80_000_000
    const val MODULE_INIT_TIMEOUT_MS = 5_000L
    const val FRAME_INSTRUCTION_LIMIT = 600_000
    const val FRAME_TIMEOUT_MS = 250L
    const val MAX_CALL_DEPTH = 32
    const val MAX_DRAW_CALLS_PER_FRAME = 8_192
    const val MAX_ARRAY_ELEMENTS = 131_072

    fun instantiate(
        program: FluxProgram,
        instructionLimit: Int = MODULE_INIT_INSTRUCTION_LIMIT,
        timeoutMs: Long = MODULE_INIT_TIMEOUT_MS
    ): FluxModuleInstance {
        val globals = Array<FluxValue>(program.globals.size) { FluxValue.Null }
        val lookup = program.structs.map { st -> st.fieldNames.withIndex().associate { it.value to it.index } }
        val vm = Evaluator(program, globals, lookup, instructionLimit, timeoutMs, "主题初始化")
        for (g in program.globals) {
            if (g.initExpr != null) {
                globals[g.slot] = vm.evalExpr(g.initExpr, emptyArray()).copyForValueSemantics()
            }
        }
        return FluxModuleInstance(program, globals, lookup)
    }

    fun renderTheme(
        instance: FluxModuleInstance,
        installId: String,
        canvas: DashCanvas,
        powerFX: PowerFXState,
        reactiveFX: ReactiveThemeState,
        snapshot: TelemetrySnapshot,
        instructionLimit: Int = FRAME_INSTRUCTION_LIMIT
    ): FluxVMException? {
        val scoped = ScopedHotDashCanvas(canvas, installId)
        val err: FluxVMException? = synchronized(instance) {
            val vm = Evaluator(instance.program, instance.globals, instance.structFieldLookup, instructionLimit, FRAME_TIMEOUT_MS, "主题绘制")
            try {
                vm.invokeFunction(
                    instance.program.entryFunctionId,
                    listOf(
                        FluxValue.HostVal(scoped),
                        FluxValue.HostVal(powerFX),
                        FluxValue.HostVal(reactiveFX),
                        FluxValue.HostVal(snapshot)
                    )
                )
                if (scoped.hitDrawLimit) {
                    throw FluxVMException(FluxVMException.Kind.DRAW_CALL_LIMIT, "单帧画布绘制调用次数超出上限（$MAX_DRAW_CALLS_PER_FRAME 次）")
                }
                null
            } catch (e: FluxVMException) {
                e
            } catch (t: Throwable) {
                FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, t.message ?: t.javaClass.simpleName)
            }
        }
        scoped.unwindRemainingSaves()
        if (err != null) {
            drawFailSafeSpeedHUD(canvas, snapshot, err.message)
            return err
        }
        return null
    }

    fun renderNitro(
        instance: FluxModuleInstance,
        installId: String,
        canvas: DashCanvas,
        ctx: NitroEffectContext,
        instructionLimit: Int = FRAME_INSTRUCTION_LIMIT
    ): FluxVMException? {
        val nitroId = instance.program.nitroFunctionId ?: return null
        val scoped = ScopedHotDashCanvas(canvas, installId)
        val err: FluxVMException? = synchronized(instance) {
            val vm = Evaluator(instance.program, instance.globals, instance.structFieldLookup, instructionLimit, FRAME_TIMEOUT_MS, "氮气特效绘制")
            try {
                vm.invokeFunction(nitroId, listOf(FluxValue.HostVal(scoped), FluxValue.HostVal(ctx)))
                if (scoped.hitDrawLimit) {
                    throw FluxVMException(FluxVMException.Kind.DRAW_CALL_LIMIT, "单帧画布绘制调用次数超出上限（$MAX_DRAW_CALLS_PER_FRAME 次）")
                }
                null
            } catch (e: FluxVMException) {
                e
            } catch (t: Throwable) {
                FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, t.message ?: t.javaClass.simpleName)
            }
        }
        scoped.unwindRemainingSaves()
        return err
    }

    fun drawFailSafeSpeedHUD(canvas: DashCanvas, snapshot: TelemetrySnapshot, errorSummary: String) {
        val sp = canvas.screen
        val m = computeScaleMetrics(sp)
        canvas.fillRect(DashRect(0.0, 0.0, sp.width, sp.height), rgba(0.0, 0.0, 0.0))
        canvas.save()
        canvas.clipOutKeepouts()
        val speedText = dashboardSpeedText(snapshot)
        val cx = sp.width * 0.44
        val cy = sp.topInset + (sp.height - sp.topInset) * 0.48
        canvas.drawText(
            text = speedText, x = cx, y = cy - mHy(m, 14.0), size = mSp(m, 118.0),
            weight = DashFontWeight.HEAVY, color = rgba(245.0, 248.0, 255.0), align = DashTextAlign.CENTER, monoDigits = true
        )
        canvas.drawText(
            text = "km/h", x = cx, y = cy + mHy(m, 48.0), size = mSp(m, 16.0),
            weight = DashFontWeight.BOLD, color = rgba(56.0, 189.0, 248.0), align = DashTextAlign.CENTER
        )
        canvas.drawText(
            text = truncateLabel("热加载安全降级: $errorSummary", 34),
            x = sp.leftInset + mWx(m, 14.0), y = sp.height - sp.bottomInset - mHy(m, 22.0),
            size = mSp(m, 12.0), weight = DashFontWeight.SEMIBOLD, color = rgba(251.0, 191.0, 36.0), align = DashTextAlign.LEFT
        )
        canvas.restore()
    }

    private sealed class Flow {
        object None : Flow()
        object Break : Flow()
        object Continue : Flow()
        data class Return(val value: FluxValue) : Flow()
    }

    private class Evaluator(
        private val program: FluxProgram,
        private val globals: Array<FluxValue>,
        private val structFieldLookup: List<Map<String, Int>>,
        private val instructionLimit: Int,
        private val timeoutMs: Long,
        private val phase: String
    ) {
        private val deadlineNs = System.nanoTime() + timeoutMs * 1_000_000L
        private var instructions = 0
        private var callDepth = 0

        private fun step() {
            instructions++
            if (instructions > instructionLimit) {
                throw FluxVMException(FluxVMException.Kind.INSTRUCTION_LIMIT, "${phase}指令数超出安全配额上限（$instructionLimit），疑似死循环已拦截")
            }
            if ((instructions and 0x3FFF) == 0 && System.nanoTime() > deadlineNs) {
                throw FluxVMException(FluxVMException.Kind.TIME_LIMIT, "${phase}耗时超出安全配额（${timeoutMs}ms），已安全中止")
            }
        }

        fun invokeFunction(funcId: Int, args: List<FluxValue>): FluxValue {
            callDepth++
            if (callDepth > MAX_CALL_DEPTH) {
                callDepth--
                throw FluxVMException(FluxVMException.Kind.CALL_DEPTH, "函数递归调用深度超出上限（$MAX_CALL_DEPTH 层）")
            }
            try {
                val fn = program.functions[funcId]
                val locals = Array<FluxValue>(maxOf(fn.localCount, args.size)) { FluxValue.Null }
                for (i in args.indices) locals[i] = args[i].copyForValueSemantics()
                val flow = execBlock(fn.body, locals)
                return if (flow is Flow.Return) flow.value else FluxValue.Null
            } finally {
                callDepth--
            }
        }

        private fun execBlock(stmts: List<FluxResolvedStmt>, locals: Array<FluxValue>): Flow {
            for (s in stmts) {
                val flow = execStmt(s, locals)
                if (flow !== Flow.None) return flow
            }
            return Flow.None
        }

        private fun execStmt(stmt: FluxResolvedStmt, locals: Array<FluxValue>): Flow {
            step()
            when (stmt) {
                is FluxResolvedStmt.InitLocal -> locals[stmt.slot] = evalExpr(stmt.expr, locals).copyForValueSemantics()
                is FluxResolvedStmt.AssignLocal -> {
                    val rhs = evalExpr(stmt.expr, locals)
                    locals[stmt.slot] = if (stmt.op == FluxAssignOp.ASSIGN) rhs.copyForValueSemantics()
                    else applyAssignOp(stmt.op, locals[stmt.slot], rhs, stmt.line)
                }
                is FluxResolvedStmt.AssignGlobal -> {
                    val rhs = evalExpr(stmt.expr, locals)
                    globals[stmt.slot] = if (stmt.op == FluxAssignOp.ASSIGN) rhs.copyForValueSemantics()
                    else applyAssignOp(stmt.op, globals[stmt.slot], rhs, stmt.line)
                }
                is FluxResolvedStmt.AssignField -> {
                    val recv = evalExpr(stmt.receiver, locals)
                    val rhs = evalExpr(stmt.expr, locals)
                    when (recv) {
                        is FluxValue.InstanceVal -> {
                            val idx = stmt.fieldIndex ?: structFieldLookup[recv.box.typeId][stmt.name]
                                ?: throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${stmt.line} 行运行错误：结构体不包含属性 .${stmt.name}")
                            recv.box.fields[idx] = if (stmt.op == FluxAssignOp.ASSIGN) rhs.copyForValueSemantics()
                            else applyAssignOp(stmt.op, recv.box.fields[idx], rhs, stmt.line)
                        }
                        is FluxValue.HostVal -> {
                            val newVal = if (stmt.op == FluxAssignOp.ASSIGN) rhs
                            else applyAssignOp(stmt.op, FluxHostBindings.getHostProperty(recv.obj, stmt.name, stmt.line), rhs, stmt.line)
                            FluxHostBindings.setHostProperty(recv.obj, stmt.name, newVal, stmt.line)
                        }
                        else -> throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${stmt.line} 行运行错误：无法给非对象属性 .${stmt.name} 赋值")
                    }
                }
                is FluxResolvedStmt.AssignIndex -> {
                    val recv = evalExpr(stmt.receiver, locals)
                    val idx = evalExpr(stmt.index, locals).asInt(stmt.line)
                    val rhs = evalExpr(stmt.expr, locals)
                    val box = (recv as? FluxValue.ArrayVal)?.box
                        ?: throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${stmt.line} 行运行错误：下标赋值目标不是数组")
                    if (idx !in 0 until box.elements.size) {
                        throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${stmt.line} 行运行错误：数组下标越界 $idx")
                    }
                    box.elements[idx] = if (stmt.op == FluxAssignOp.ASSIGN) rhs.copyForValueSemantics()
                    else applyAssignOp(stmt.op, box.elements[idx], rhs, stmt.line)
                }
                is FluxResolvedStmt.ExprStmt -> evalExpr(stmt.expr, locals)
                is FluxResolvedStmt.IfStmt -> {
                    var matched = true
                    for (c in stmt.conditions) {
                        val v = evalExpr(c.expr, locals)
                        if (c.localSlot != null) {
                            if (v.isNull) { matched = false; break }
                            locals[c.localSlot] = v.copyForValueSemantics()
                        } else if (v !is FluxValue.BoolVal || !v.v) {
                            matched = false; break
                        }
                    }
                    if (matched) return execBlock(stmt.thenBody, locals)
                    if (stmt.elseBody != null) return execBlock(stmt.elseBody, locals)
                }
                is FluxResolvedStmt.GuardStmt -> {
                    for (c in stmt.conditions) {
                        val v = evalExpr(c.expr, locals)
                        if (c.localSlot != null) {
                            if (v.isNull) return execBlock(stmt.elseBody, locals)
                            locals[c.localSlot] = v.copyForValueSemantics()
                        } else if (v !is FluxValue.BoolVal || !v.v) {
                            return execBlock(stmt.elseBody, locals)
                        }
                    }
                }
                is FluxResolvedStmt.SwitchStmt -> {
                    val subject = evalExpr(stmt.subject, locals)
                    for (c in stmt.cases) {
                        if (c.patterns.isEmpty()) return execBlock(c.body, locals)
                        if (c.patterns.any { FluxValue.isEqual(subject, evalExpr(it, locals)) }) {
                            val flow = execBlock(c.body, locals)
                            return if (flow === Flow.Break) Flow.None else flow
                        }
                    }
                }
                is FluxResolvedStmt.ForRange -> {
                    val sVal = evalExpr(stmt.start, locals).asInt(stmt.line)
                    val eVal = evalExpr(stmt.end, locals).asInt(stmt.line)
                    val upper = if (stmt.inclusive) eVal else (eVal - 1)
                    var i = sVal
                    while (i <= upper) {
                        step()
                        locals[stmt.varSlot] = FluxValue.IntVal(i)
                        val flow = execBlock(stmt.body, locals)
                        if (flow === Flow.Break) break
                        if (flow is Flow.Return) return flow
                        if (i == Int.MAX_VALUE) break
                        i++
                    }
                }
                is FluxResolvedStmt.ForEach -> {
                    when (val iter = evalExpr(stmt.iterable, locals)) {
                        is FluxValue.ArrayVal -> {
                            val snap = ArrayList(iter.box.elements)
                            for (elem in snap) {
                                step()
                                locals[stmt.varSlot] = elem.copyForValueSemantics()
                                val flow = execBlock(stmt.body, locals)
                                if (flow === Flow.Break) break
                                if (flow is Flow.Return) return flow
                            }
                        }
                        is FluxValue.StringVal -> {
                            val str = iter.v
                            for (idx in 0 until str.length) {
                                step()
                                locals[stmt.varSlot] = FluxValue.StringVal(str[idx].toString())
                                val flow = execBlock(stmt.body, locals)
                                if (flow === Flow.Break) break
                                if (flow is Flow.Return) return flow
                            }
                        }
                        else -> throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${stmt.line} 行运行错误：for-in 仅支持遍历数组或字符串")
                    }
                }
                is FluxResolvedStmt.WhileStmt -> {
                    while (true) {
                        step()
                        val cv = evalExpr(stmt.cond, locals)
                        if (cv !is FluxValue.BoolVal || !cv.v) break
                        val flow = execBlock(stmt.body, locals)
                        if (flow === Flow.Break) break
                        if (flow is Flow.Return) return flow
                    }
                }
                FluxResolvedStmt.BreakStmt -> return Flow.Break
                FluxResolvedStmt.ContinueStmt -> return Flow.Continue
                is FluxResolvedStmt.ReturnStmt -> return Flow.Return(stmt.expr?.let { evalExpr(it, locals) } ?: FluxValue.Null)
            }
            return Flow.None
        }

        fun evalExpr(expr: FluxResolvedExpr, locals: Array<FluxValue>): FluxValue {
            step()
            return when (expr) {
                FluxResolvedExpr.NilLit -> FluxValue.Null
                is FluxResolvedExpr.BoolLit -> FluxValue.BoolVal(expr.value)
                is FluxResolvedExpr.IntLit -> FluxValue.IntVal(expr.value)
                is FluxResolvedExpr.DoubleLit -> FluxValue.DoubleVal(expr.value)
                is FluxResolvedExpr.StringLit -> FluxValue.StringVal(expr.value)
                is FluxResolvedExpr.HostEnum -> FluxValue.HostEnumVal(expr.typeName, expr.caseName)
                is FluxResolvedExpr.UserEnum -> FluxValue.UserEnumVal(expr.enumTypeId, expr.caseIndex)
                is FluxResolvedExpr.HostConst -> FluxHostBindings.evalConstant(expr.constant)
                is FluxResolvedExpr.LoadLocal -> locals[expr.slot]
                is FluxResolvedExpr.LoadGlobal -> globals[expr.slot]
                is FluxResolvedExpr.StringInterp -> {
                    val sb = StringBuilder()
                    for (p in expr.parts) sb.append(evalExpr(p, locals).stringify())
                    FluxValue.StringVal(sb.toString())
                }
                is FluxResolvedExpr.ArrayLit -> {
                    if (expr.items.size > MAX_ARRAY_ELEMENTS) {
                        throw FluxVMException(FluxVMException.Kind.ARRAY_SIZE_LIMIT, "数组元素数量超出沙箱内存上限（$MAX_ARRAY_ELEMENTS）")
                    }
                    val list = ArrayList<FluxValue>(expr.items.size)
                    for (item in expr.items) list.add(evalExpr(item, locals).copyForValueSemantics())
                    FluxValue.ArrayVal(FluxArrayBox(list))
                }
                is FluxResolvedExpr.Unary -> {
                    val v = evalExpr(expr.inner, locals)
                    when (expr.op) {
                        FluxUnaryOp.NEG -> when (v) {
                            is FluxValue.IntVal -> FluxValue.IntVal(-v.v)
                            is FluxValue.DoubleVal -> FluxValue.DoubleVal(-v.v)
                            else -> throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：一元负号仅支持数值")
                        }
                        FluxUnaryOp.NOT -> FluxValue.BoolVal(!v.asBool(expr.line))
                    }
                }
                is FluxResolvedExpr.Binary -> when (expr.op) {
                    FluxBinOp.AND -> {
                        val l = evalExpr(expr.lhs, locals).asBool(expr.line)
                        if (!l) FluxValue.BoolVal(false) else FluxValue.BoolVal(evalExpr(expr.rhs, locals).asBool(expr.line))
                    }
                    FluxBinOp.OR -> {
                        val l = evalExpr(expr.lhs, locals).asBool(expr.line)
                        if (l) FluxValue.BoolVal(true) else FluxValue.BoolVal(evalExpr(expr.rhs, locals).asBool(expr.line))
                    }
                    FluxBinOp.NIL_COALESCE -> {
                        val l = evalExpr(expr.lhs, locals)
                        if (l.isNull) evalExpr(expr.rhs, locals) else l
                    }
                    else -> evalBinary(expr.op, evalExpr(expr.lhs, locals), evalExpr(expr.rhs, locals), expr.line)
                }
                is FluxResolvedExpr.Ternary -> {
                    val c = evalExpr(expr.cond, locals)
                    if (c is FluxValue.BoolVal && c.v) evalExpr(expr.thenExpr, locals) else evalExpr(expr.elseExpr, locals)
                }
                is FluxResolvedExpr.CallUserFunc -> invokeFunction(expr.funcId, expr.args.map { evalExpr(it, locals) })
                is FluxResolvedExpr.ConstructStruct -> {
                    val meta = program.structs[expr.structTypeId]
                    val fields = Array(expr.fieldArgs.size) { i -> evalExpr(expr.fieldArgs[i], locals).copyForValueSemantics() }
                    FluxValue.InstanceVal(FluxInstanceBox(expr.structTypeId, meta.isClass, fields))
                }
                is FluxResolvedExpr.CallHostFunc -> FluxHostBindings.evalHostFunc(expr.funcId, expr.args.map { evalExpr(it, locals) }, expr.line)
                is FluxResolvedExpr.CallCanvasMethod -> {
                    val recv = evalExpr(expr.receiver, locals)
                    val canvas = ((recv as? FluxValue.HostVal)?.obj as? DashCanvas)
                        ?: throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：期望 DashCanvas 接收者")
                    FluxHostBindings.evalCanvasMethod(canvas, expr.method, expr.args.map { evalExpr(it, locals) }, expr.line)
                }
                is FluxResolvedExpr.CallPathMethod -> {
                    val recv = evalExpr(expr.receiver, locals)
                    val path = ((recv as? FluxValue.HostVal)?.obj as? DashPath)
                        ?: throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：期望 DashPath 接收者")
                    FluxHostBindings.evalPathMethod(path, expr.method, expr.args.map { evalExpr(it, locals) }, expr.line)
                }
                is FluxResolvedExpr.CallRectInsetBy -> {
                    val recv = evalExpr(expr.receiver, locals)
                    val rect = ((recv as? FluxValue.HostVal)?.obj as? DashRect)
                        ?: throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：insetBy 仅支持 DashRect")
                    FluxValue.HostVal(rect.insetBy(evalExpr(expr.dx, locals).asDouble(expr.line), evalExpr(expr.dy, locals).asDouble(expr.line)))
                }
                is FluxResolvedExpr.CallArrayAppend -> {
                    val target = if (expr.isGlobal) globals[expr.targetSlot] else locals[expr.targetSlot]
                    val box = (target as? FluxValue.ArrayVal)?.box
                        ?: throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：append 仅支持数组")
                    if (box.elements.size >= MAX_ARRAY_ELEMENTS) {
                        throw FluxVMException(FluxVMException.Kind.ARRAY_SIZE_LIMIT, "数组元素数量超出上限（$MAX_ARRAY_ELEMENTS）")
                    }
                    box.elements.add(evalExpr(expr.value, locals).copyForValueSemantics())
                    FluxValue.Null
                }
                is FluxResolvedExpr.CallArrayAppendExpr -> {
                    val target = evalExpr(expr.receiver, locals)
                    val box = (target as? FluxValue.ArrayVal)?.box
                        ?: throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：append 仅支持数组")
                    if (box.elements.size >= MAX_ARRAY_ELEMENTS) {
                        throw FluxVMException(FluxVMException.Kind.ARRAY_SIZE_LIMIT, "数组元素数量超出上限（$MAX_ARRAY_ELEMENTS）")
                    }
                    box.elements.add(evalExpr(expr.value, locals).copyForValueSemantics())
                    FluxValue.Null
                }
                is FluxResolvedExpr.CallContains -> {
                    val recv = evalExpr(expr.receiver, locals)
                    val needle = evalExpr(expr.value, locals)
                    when (recv) {
                        is FluxValue.StringVal -> FluxValue.BoolVal(recv.v.contains(needle.asString(expr.line)))
                        is FluxValue.ArrayVal -> FluxValue.BoolVal(recv.box.elements.any { FluxValue.isEqual(it, needle) })
                        else -> throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：contains 仅支持字符串或数组")
                    }
                }
                is FluxResolvedExpr.GetField -> {
                    val recv = evalExpr(expr.receiver, locals)
                    if (recv.isNull) {
                        if (expr.optional) return FluxValue.Null
                        throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：尝试在 nil 上读取属性 .${expr.name}")
                    }
                    when (recv) {
                        is FluxValue.ArrayVal -> when (expr.name) {
                            "count" -> FluxValue.IntVal(recv.box.elements.size)
                            "isEmpty" -> FluxValue.BoolVal(recv.box.elements.isEmpty())
                            else -> throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：数组不支持属性 .${expr.name}")
                        }
                        is FluxValue.StringVal -> when (expr.name) {
                            "count" -> FluxValue.IntVal(recv.v.length)
                            "isEmpty" -> FluxValue.BoolVal(recv.v.isEmpty())
                            else -> throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：字符串不支持属性 .${expr.name}")
                        }
                        is FluxValue.InstanceVal -> {
                            val idx = expr.fieldIndex ?: structFieldLookup[recv.box.typeId][expr.name]
                            if (idx != null) recv.box.fields[idx]
                            else {
                                val compFn = program.structs[recv.box.typeId].computedPropFuncs[expr.name]
                                    ?: throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：结构体不包含属性 .${expr.name}")
                                invokeFunction(compFn, listOf(recv))
                            }
                        }
                        is FluxValue.UserEnumVal -> {
                            val compFn = program.enums[recv.enumTypeId].computedPropFuncs[expr.name]
                                ?: throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：枚举不包含属性 .${expr.name}")
                            invokeFunction(compFn, listOf(recv))
                        }
                        is FluxValue.HostVal -> FluxHostBindings.getHostProperty(recv.obj, expr.name, expr.line)
                        else -> throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：不支持访问属性 .${expr.name}")
                    }
                }
                is FluxResolvedExpr.GetIndex -> {
                    val recv = evalExpr(expr.receiver, locals)
                    val idx = evalExpr(expr.index, locals).asInt(expr.line)
                    val box = (recv as? FluxValue.ArrayVal)?.box
                        ?: throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：下标读取仅支持数组")
                    if (idx !in 0 until box.elements.size) {
                        throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 ${expr.line} 行运行错误：数组下标越界 $idx")
                    }
                    box.elements[idx]
                }
            }
        }

        private fun applyAssignOp(op: FluxAssignOp, cur: FluxValue, rhs: FluxValue, line: Int): FluxValue = when (op) {
            FluxAssignOp.ASSIGN -> rhs.copyForValueSemantics()
            FluxAssignOp.ADD_ASSIGN -> evalBinary(FluxBinOp.ADD, cur, rhs, line)
            FluxAssignOp.SUB_ASSIGN -> evalBinary(FluxBinOp.SUB, cur, rhs, line)
            FluxAssignOp.MUL_ASSIGN -> evalBinary(FluxBinOp.MUL, cur, rhs, line)
            FluxAssignOp.DIV_ASSIGN -> evalBinary(FluxBinOp.DIV, cur, rhs, line)
        }

        private fun evalBinary(op: FluxBinOp, l: FluxValue, r: FluxValue, line: Int): FluxValue = when (op) {
            FluxBinOp.EQ -> FluxValue.BoolVal(FluxValue.isEqual(l, r))
            FluxBinOp.NOT_EQ -> FluxValue.BoolVal(!FluxValue.isEqual(l, r))
            FluxBinOp.ADD -> when {
                l is FluxValue.IntVal && r is FluxValue.IntVal -> FluxValue.IntVal(l.v + r.v)
                l is FluxValue.DoubleVal && r is FluxValue.DoubleVal -> FluxValue.DoubleVal(l.v + r.v)
                l is FluxValue.IntVal && r is FluxValue.DoubleVal -> FluxValue.DoubleVal(l.v.toDouble() + r.v)
                l is FluxValue.DoubleVal && r is FluxValue.IntVal -> FluxValue.DoubleVal(l.v + r.v.toDouble())
                l is FluxValue.StringVal && r is FluxValue.StringVal -> FluxValue.StringVal(l.v + r.v)
                else -> throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 $line 行运行错误：+ 运算类型不匹配")
            }
            FluxBinOp.SUB -> when {
                l is FluxValue.IntVal && r is FluxValue.IntVal -> FluxValue.IntVal(l.v - r.v)
                l is FluxValue.DoubleVal && r is FluxValue.DoubleVal -> FluxValue.DoubleVal(l.v - r.v)
                l is FluxValue.IntVal && r is FluxValue.DoubleVal -> FluxValue.DoubleVal(l.v.toDouble() - r.v)
                l is FluxValue.DoubleVal && r is FluxValue.IntVal -> FluxValue.DoubleVal(l.v - r.v.toDouble())
                else -> throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 $line 行运行错误：- 运算类型不匹配")
            }
            FluxBinOp.MUL -> when {
                l is FluxValue.IntVal && r is FluxValue.IntVal -> FluxValue.IntVal(l.v * r.v)
                l is FluxValue.DoubleVal && r is FluxValue.DoubleVal -> FluxValue.DoubleVal(l.v * r.v)
                l is FluxValue.IntVal && r is FluxValue.DoubleVal -> FluxValue.DoubleVal(l.v.toDouble() * r.v)
                l is FluxValue.DoubleVal && r is FluxValue.IntVal -> FluxValue.DoubleVal(l.v * r.v.toDouble())
                else -> throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 $line 行运行错误：* 运算类型不匹配")
            }
            FluxBinOp.DIV -> when {
                l is FluxValue.IntVal && r is FluxValue.IntVal -> {
                    if (r.v == 0) throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 $line 行运行错误：整数除零错误")
                    FluxValue.IntVal(l.v / r.v)
                }
                l is FluxValue.DoubleVal && r is FluxValue.DoubleVal -> FluxValue.DoubleVal(if (r.v == 0.0) 0.0 else l.v / r.v)
                l is FluxValue.IntVal && r is FluxValue.DoubleVal -> FluxValue.DoubleVal(if (r.v == 0.0) 0.0 else l.v.toDouble() / r.v)
                l is FluxValue.DoubleVal && r is FluxValue.IntVal -> FluxValue.DoubleVal(if (r.v == 0) 0.0 else l.v / r.v.toDouble())
                else -> throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 $line 行运行错误：/ 运算类型不匹配")
            }
            FluxBinOp.MOD -> {
                val a = l.asInt(line); val b = r.asInt(line)
                if (b == 0) throw FluxVMException(FluxVMException.Kind.RUNTIME_ERROR, "第 $line 行运行错误：取模除零错误")
                FluxValue.IntVal(a % b)
            }
            FluxBinOp.LT -> FluxValue.BoolVal(l.asDouble(line) < r.asDouble(line))
            FluxBinOp.LT_EQ -> FluxValue.BoolVal(l.asDouble(line) <= r.asDouble(line))
            FluxBinOp.GT -> FluxValue.BoolVal(l.asDouble(line) > r.asDouble(line))
            FluxBinOp.GT_EQ -> FluxValue.BoolVal(l.asDouble(line) >= r.asDouble(line))
            FluxBinOp.BIT_AND -> FluxValue.IntVal(l.asInt(line) and r.asInt(line))
            FluxBinOp.BIT_OR -> FluxValue.IntVal(l.asInt(line) or r.asInt(line))
            FluxBinOp.BIT_XOR -> FluxValue.IntVal(l.asInt(line) xor r.asInt(line))
            FluxBinOp.SHL -> FluxValue.IntVal(l.asInt(line) shl r.asInt(line))
            FluxBinOp.SHR -> FluxValue.IntVal(l.asInt(line) shr r.asInt(line))
            FluxBinOp.AND, FluxBinOp.OR, FluxBinOp.NIL_COALESCE -> FluxValue.Null
        }
    }
}
