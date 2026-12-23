package com.opencar.browser

import org.junit.Assert.assertEquals
import org.junit.Test

class AddressResolverTest {
    @Test fun addsHttpsToHost() { assertEquals("https://example.com", AddressResolver.resolve("example.com")) }
    @Test fun preservesExplicitScheme() { assertEquals("http://example.com", AddressResolver.resolve("http://example.com")) }
    @Test fun encodesSearchText() { assertEquals("https://www.google.com/search?q=OpenCar%20browser", AddressResolver.resolve("OpenCar browser")) }
}
