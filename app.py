from __future__ import annotations

import json

import pandas as pd
import plotly.express as px
import streamlit as st

from src.agent.chatbi_agent import ChatBIAgent
from src.config import get_settings


st.set_page_config(page_title="ChatBI Demo", layout="wide")
st.title("ChatBI Demo")

settings = get_settings()

with st.sidebar:
    st.subheader("连接")
    st.caption(f"MySQL: {settings.mysql_host}:{settings.mysql_port}/{settings.mysql_database}")
    st.caption(f"Model: {settings.deepseek_model}")
    st.divider()
    st.subheader("示例问题")
    examples = [
        "上周各地市投诉量排名是多少？",
        "最近一个月南京宽带流失率是多少？",
        "哪个小区掉线投诉最多？",
        "南京本月投诉量和网络质差率是否一起上升？",
    ]
    for example in examples:
        if st.button(example, use_container_width=True):
            st.session_state["pending_question"] = example


if "messages" not in st.session_state:
    st.session_state["messages"] = []

for message in st.session_state["messages"]:
    with st.chat_message(message["role"]):
        st.markdown(message["content"])

question = st.chat_input("问一个电信经营分析问题")
if not question and "pending_question" in st.session_state:
    question = st.session_state.pop("pending_question")

if question:
    st.session_state["messages"].append({"role": "user", "content": question})
    with st.chat_message("user"):
        st.markdown(question)

    with st.chat_message("assistant"):
        with st.spinner("正在理解问题、生成 SQL 并查询 MySQL..."):
            agent = ChatBIAgent.from_settings(settings)
            result = agent.ask(question)

        if not result.success:
            st.error(result.answer)
            st.session_state["messages"].append({"role": "assistant", "content": result.answer})
        else:
            st.markdown(result.answer)
            st.session_state["messages"].append({"role": "assistant", "content": result.answer})

            with st.expander("生成 SQL", expanded=True):
                st.code(result.sql, language="sql")

            if result.rows:
                df = pd.DataFrame(result.rows)
                st.dataframe(df, use_container_width=True)

                if result.chart and len(df.columns) >= 2:
                    chart_type = result.chart.get("type", "bar")
                    x_col = result.chart.get("x") or df.columns[0]
                    y_col = result.chart.get("y") or df.columns[1]
                    if x_col in df.columns and y_col in df.columns:
                        if chart_type == "line":
                            fig = px.line(df, x=x_col, y=y_col, markers=True)
                        else:
                            fig = px.bar(df, x=x_col, y=y_col)
                        st.plotly_chart(fig, use_container_width=True)

            with st.expander("调试信息"):
                st.json(json.loads(result.debug_json()))
