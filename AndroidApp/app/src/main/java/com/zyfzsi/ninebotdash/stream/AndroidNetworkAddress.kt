// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.stream

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import java.net.Inet4Address
import java.net.NetworkInterface

/**
 * Android network interface & Wi-Fi Network discovery utilities.
 *
 * Critical for dual-link Ninebot streaming:
 * - Wi-Fi Direct (P2P): dashboard is Group Owner (typically 192.168.49.1) on `p2p*` interface.
 * - Manual Wi-Fi AP: dashboard AP (typically 192.168.1.1) has NO internet, so Android 10+
 *   would route unbound UDP sockets over 4G/5G unless bound via `ConnectivityManager` Wi-Fi `Network`.
 */
object AndroidNetworkAddress {

    data class InterfaceIPv4(val name: String, val ip: String)

    fun allInterfaceIPv4(): List<InterfaceIPv4> {
        val result = mutableListOf<InterfaceIPv4>()
        runCatching {
            val ifaces = NetworkInterface.getNetworkInterfaces() ?: return@runCatching
            while (ifaces.hasMoreElements()) {
                val iface = ifaces.nextElement()
                if (!iface.isUp || iface.isLoopback) continue
                val addrs = iface.inetAddresses
                while (addrs.hasMoreElements()) {
                    val addr = addrs.nextElement()
                    if (addr is Inet4Address && !addr.isLoopbackAddress) {
                        val ip = addr.hostAddress ?: continue
                        result.add(InterfaceIPv4(iface.name, ip))
                    }
                }
            }
        }
        return result
    }

    fun allIPv4Summary(): List<String> = allInterfaceIPv4().map { "${it.name}=${it.ip}" }

    fun p2pIPv4(): String? = allInterfaceIPv4()
        .firstOrNull { it.name.startsWith("p2p", ignoreCase = true) }?.ip

    fun wifiIPv4(): String? = allInterfaceIPv4()
        .firstOrNull { it.name.startsWith("wlan", ignoreCase = true) }?.ip

    fun preferredIPv4(): String {
        val all = allInterfaceIPv4()
        return all.firstOrNull { it.name.startsWith("wlan", ignoreCase = true) }?.ip
            ?: all.firstOrNull { it.name.startsWith("p2p", ignoreCase = true) }?.ip
            ?: all.firstOrNull { it.name.startsWith("eth", ignoreCase = true) }?.ip
            ?: all.firstOrNull()?.ip
            ?: "127.0.0.1"
    }

    /**
     * Checks whether two IPv4 addresses belong to the same `/24` subnet.
     */
    fun isSameSubnet24(ipA: String?, ipB: String?): Boolean {
        val a = ipv4Prefix24(ipA) ?: return false
        val b = ipv4Prefix24(ipB) ?: return false
        return a == b
    }

    private fun ipv4Prefix24(ip: String?): String? {
        val parts = ip?.trim()?.split(".") ?: return null
        if (parts.size != 4) return null
        for (p in parts) {
            val v = p.toIntOrNull() ?: return null
            if (v !in 0..255) return null
        }
        return "${parts[0]}.${parts[1]}.${parts[2]}"
    }

    /**
     * Pure local-interface selection logic (JVM unit-testable) when talking to [targetIp]:
     * 1. Loopback target (`127.x.x.x`) -> `127.0.0.1`
     * 2. Exact interface name match if [preferredInterfaceName] is known (e.g. `group.interface` = `p2p-wlan0-0`)
     * 3. Exact /24 subnet match (e.g., `p2p-wlan0-0` on `192.168.49.x` for GO `192.168.49.1`,
     *    or `wlan0` on `192.168.1.x` for AP `192.168.1.1`)
     * 4. `p2p*` ONLY if [preferP2p] (never falling back to an unrelated off-subnet `wlan*`),
     *    otherwise `wlan*` for manual Wi-Fi AP / custom-routed IP mode.
     */
    fun selectLocalIPv4(
        interfaces: List<InterfaceIPv4>,
        targetIp: String,
        preferP2p: Boolean,
        preferredInterfaceName: String? = null
    ): String? {
        if (targetIp.startsWith("127.")) return "127.0.0.1"
        if (!preferredInterfaceName.isNullOrBlank()) {
            interfaces.firstOrNull { it.name.equals(preferredInterfaceName, ignoreCase = true) }?.ip?.let { return it }
        }
        val prefix24 = ipv4Prefix24(targetIp)
        if (prefix24 != null) {
            val sameSubnet = interfaces.filter { it.ip.startsWith("$prefix24.") }
            if (sameSubnet.isNotEmpty()) {
                val preferred = if (preferP2p) {
                    sameSubnet.firstOrNull { it.name.startsWith("p2p", ignoreCase = true) }
                } else {
                    sameSubnet.firstOrNull { it.name.startsWith("wlan", ignoreCase = true) }
                }
                return (preferred ?: sameSubnet.first()).ip
            }
        }
        return if (preferP2p) {
            interfaces.firstOrNull { it.name.startsWith("p2p", ignoreCase = true) }?.ip
        } else {
            interfaces.firstOrNull { it.name.startsWith("wlan", ignoreCase = true) }?.ip
        }
    }

    /**
     * Resolves the best local interface IPv4 to bind when talking to [targetIp].
     */
    fun resolveLocalIPv4(
        targetIp: String,
        preferP2p: Boolean,
        preferredInterfaceName: String? = null
    ): String? = selectLocalIPv4(
        interfaces = allInterfaceIPv4(),
        targetIp = targetIp,
        preferP2p = preferP2p,
        preferredInterfaceName = preferredInterfaceName
    )

    /**
     * Checks whether a local IPv4 on [preferredInterfaceName] or in [targetIp]'s `/24` subnet is ready.
     */
    fun hasReadyLocalIPv4ForTarget(targetIp: String, preferredInterfaceName: String? = null): Boolean {
        if (targetIp.startsWith("127.")) return true
        val all = allInterfaceIPv4()
        if (!preferredInterfaceName.isNullOrBlank() &&
            all.any { it.name.equals(preferredInterfaceName, ignoreCase = true) }
        ) {
            return true
        }
        val prefix24 = targetIp.split(".").takeIf { it.size == 4 }?.take(3)?.joinToString(".") ?: return false
        return all.any { it.ip.startsWith("$prefix24.") }
    }

    /**
     * Finds the exact Android [Network] for both Wi-Fi Direct (`p2p*`) and offline Wi-Fi AP (`wlan*`),
     * preventing Android 10-16 from silently blackholing UDP packets onto cellular 4G/5G or the wrong interface.
     */
    @Suppress("DEPRECATION")
    fun findNetworkForTarget(
        context: Context,
        preferredInterfaceName: String?,
        targetIp: String,
        preferP2p: Boolean = false
    ): Network? {
        if (targetIp.startsWith("127.")) return null
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return null
        return runCatching {
            val networks = cm.allNetworks
            // 1. Exact LinkProperties.interfaceName match (critical for p2p-wlan0-0 on Android 10-16)
            if (!preferredInterfaceName.isNullOrBlank()) {
                networks.firstOrNull { net ->
                    cm.getLinkProperties(net)?.interfaceName.equals(preferredInterfaceName, ignoreCase = true)
                }?.let { return@runCatching it }
            }

            // 2. Exact /24 subnet match on LinkProperties.linkAddresses (works for both 192.168.49.x and 192.168.1.x)
            val prefix24 = targetIp.split(".").takeIf { it.size == 4 }?.take(3)?.joinToString(".")
            if (prefix24 != null) {
                networks.firstOrNull { net ->
                    val addrs = cm.getLinkProperties(net)?.linkAddresses ?: return@firstOrNull false
                    addrs.any { la ->
                        val addr = la.address
                        addr is Inet4Address && addr.hostAddress?.startsWith("$prefix24.") == true
                    }
                }?.let { return@runCatching it }
            }

            // 3. Transport fallback: never pin a P2P socket to regular wlan0 if ROM hides P2P from ConnectivityManager
            if (preferP2p) {
                networks.firstOrNull { net ->
                    cm.getLinkProperties(net)?.interfaceName?.startsWith("p2p", ignoreCase = true) == true
                }
            } else {
                findWifiNetwork(context)
            }
        }.getOrNull()
    }

    /**
     * Finds an active Android Wi-Fi [Network] WITHOUT requiring `NET_CAPABILITY_VALIDATED`,
     * so sockets can be pinned to Ninebot's offline dashboard AP even when mobile data is active.
     */
    @Suppress("DEPRECATION")
    fun findWifiNetwork(context: Context): Network? {
        val cm = context.getSystemService(Context.CONNECTIVITY_SERVICE) as? ConnectivityManager ?: return null
        return runCatching {
            val wifiNets = cm.allNetworks.filter { net ->
                val caps = cm.getNetworkCapabilities(net) ?: return@filter false
                caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)
            }
            wifiNets.firstOrNull { net ->
                cm.getLinkProperties(net)?.interfaceName?.startsWith("p2p", ignoreCase = true) != true
            } ?: wifiNets.firstOrNull()
        }.getOrNull()
    }
}
