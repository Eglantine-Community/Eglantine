// SPDX-FileCopyrightText: Copyright 2026 Eglantine Emulator Project
// SPDX-License-Identifier: GPL-3.0-or-later

#pragma once

#include <functional>
#include <memory>
#include <utility>

template <typename T>
class LazyTab {
public:
    explicit LazyTab(std::function<std::unique_ptr<T>()> make_) : make{std::move(make_)} {}

    T* get() {
        if (!tab) {
            tab = std::exchange(make, {})();
        }
        return tab.get();
    }

    T* operator->() {
        return get();
    }

    T* Built() const {
        return tab.get();
    }

private:
    std::function<std::unique_ptr<T>()> make;
    std::unique_ptr<T> tab;
};
