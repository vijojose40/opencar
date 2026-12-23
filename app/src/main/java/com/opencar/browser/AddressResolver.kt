package com.opencar.browser

import java.net.URLEncoder
import java.nio.charset.StandardCharsets

object AddressResolver {
    fun resolve(input: String): String {
        val value = input.trim()
        return when {
            value.isEmpty() -> ""
            value.matches(Regex("(?i)https?://.*")) -> value
            value.contains('.') && !value.contains(' ') -> "https://$value"
            else -> "https://www.google.com/search?q=" + URLEncoder.encode(value, StandardCharsets.UTF_8).replace("+", "%20")
        }
    }
}
