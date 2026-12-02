const LL_CHART_COLORS = {
  text: "#36546a",
  axis: "rgba(10, 41, 72, 0.22)",
  split: "rgba(10, 41, 72, 0.09)",
  tooltip: "#061d34",
  cyan: "#00a8e8",
  surface: "#f8fbfd",
};

const styledCharts = new WeakSet();

function chartAxisStyle(axis = {}) {
  return {
    ...axis,
    axisLine: {
      ...(axis.axisLine ?? {}),
      lineStyle: {
        ...(axis.axisLine?.lineStyle ?? {}),
        color: LL_CHART_COLORS.axis,
      },
    },
    axisTick: {
      ...(axis.axisTick ?? {}),
      lineStyle: {
        ...(axis.axisTick?.lineStyle ?? {}),
        color: LL_CHART_COLORS.axis,
      },
    },
    axisLabel: {
      ...(axis.axisLabel ?? {}),
      color: LL_CHART_COLORS.text,
      fontSize: 11,
    },
    splitLine: {
      ...(axis.splitLine ?? {}),
      lineStyle: {
        ...(axis.splitLine?.lineStyle ?? {}),
        color: LL_CHART_COLORS.split,
        type: "dashed",
      },
    },
  };
}

function seriesStyle(series = {}) {
  const styled = {
    ...series,
    emphasis: {
      ...(series.emphasis ?? {}),
      focus: series.emphasis?.focus ?? "series",
      scale: true,
    },
  };

  if (series.type === "bar") {
    styled.itemStyle = {
      ...(series.itemStyle ?? {}),
      borderRadius: [4, 4, 0, 0],
      borderWidth: 0,
    };
    styled.barMaxWidth = series.barMaxWidth ?? 34;
  }

  if (series.type === "line") {
    styled.smooth = series.smooth ?? 0.26;
    styled.showSymbol = false;
    styled.lineStyle = {
      ...(series.lineStyle ?? {}),
      width: 2.5,
      shadowBlur: 7,
      shadowColor: "rgba(0, 168, 232, 0.2)",
    };
  }

  if (series.type === "pie") {
    styled.padAngle = series.padAngle ?? 1.5;
    styled.itemStyle = {
      ...(series.itemStyle ?? {}),
      borderColor: LL_CHART_COLORS.surface,
      borderWidth: 2,
      borderRadius: 3,
    };
  }

  return styled;
}

function enhanceCharts() {
  if (!window.echarts?.getInstanceByDom) {
    return;
  }

  document.querySelectorAll(".dashboard .g-chart .chart").forEach((element) => {
    const chart = window.echarts.getInstanceByDom(element);
    if (!chart || styledCharts.has(chart)) {
      return;
    }

    const current = chart.getOption();
    const xAxis = Array.isArray(current.xAxis)
      ? current.xAxis.map(chartAxisStyle)
      : current.xAxis;
    const yAxis = Array.isArray(current.yAxis)
      ? current.yAxis.map(chartAxisStyle)
      : current.yAxis;
    const series = Array.isArray(current.series)
      ? current.series.map(seriesStyle)
      : current.series;

    chart.setOption({
      animationDuration: 650,
      animationDurationUpdate: 350,
      animationEasing: "cubicOut",
      textStyle: {
        color: LL_CHART_COLORS.text,
        fontFamily: "Inter, system-ui, sans-serif",
      },
      tooltip: {
        backgroundColor: LL_CHART_COLORS.tooltip,
        borderColor: LL_CHART_COLORS.cyan,
        borderWidth: 1,
        padding: [9, 12],
        textStyle: { color: "#f4f9fc", fontSize: 12 },
        extraCssText: "border-radius:6px;box-shadow:0 12px 30px rgba(6,29,52,.22)",
      },
      legend: {
        textStyle: { color: LL_CHART_COLORS.text, fontSize: 11 },
        itemWidth: 12,
        itemHeight: 8,
        itemGap: 14,
      },
      xAxis,
      yAxis,
      series,
    });

    styledCharts.add(chart);
  });
}

function scheduleChartEnhancement() {
  window.requestAnimationFrame(enhanceCharts);
}

document.addEventListener("DOMContentLoaded", () => {
  scheduleChartEnhancement();

  const observer = new MutationObserver(scheduleChartEnhancement);
  observer.observe(document.body, { childList: true, subtree: true });

  let attempts = 0;
  const initialRefresh = window.setInterval(() => {
    enhanceCharts();
    attempts += 1;
    if (attempts >= 20) {
      window.clearInterval(initialRefresh);
    }
  }, 500);
});
