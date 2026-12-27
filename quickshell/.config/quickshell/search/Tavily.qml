pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// https://docs.tavily.com/documentation/api-reference/endpoint/search
Singleton {
	id: root
	property var response: null     // { answer, results: [{ title, url, content }] }
	property string error
	property var request: null      // the search in flight, if any
	readonly property bool searching: request !== null
	readonly property alias history: saved.searches   // [{ query, topic }], newest first

	function search(query: string, topic: string, deep: bool): void {
		clear()
		saved.searches = [{ query, topic }, ...saved.searches.filter(entry => entry.query !== query)].slice(0, 5)
		historyFile.writeAdapter()

		const xhr = new XMLHttpRequest()
		request = xhr
		xhr.onreadystatechange = () => {
			if (xhr.readyState !== XMLHttpRequest.DONE || xhr !== root.request) return
			root.request = null
			if (xhr.status === 200) root.response = JSON.parse(xhr.responseText)
			else root.error = describeError(xhr)
		}
		xhr.open("POST", "https://api.tavily.com/search")
		xhr.setRequestHeader("Authorization", "Bearer " + Quickshell.env("TAVILY_API_KEY"))
		xhr.setRequestHeader("Content-Type", "application/json")
		xhr.send(JSON.stringify({
			query,
			topic,
			search_depth: deep ? "advanced" : "basic",
			include_answer: deep ? "advanced" : "basic",
			max_results: 6
		}))
	}

	function clear(): void {
		const pending = request
		request = null
		pending?.abort()
		response = null
		error = ""
	}

	function describeError(xhr: var): string {
		if (!xhr.status) return "Can't reach Tavily"
		try {
			const detail = JSON.parse(xhr.responseText).detail
			return detail.error ?? detail[0].msg
		} catch (e) {
			return `Tavily error ${xhr.status}`
		}
	}

	FileView {
		id: historyFile
		path: Quickshell.statePath("search-history.json")
		blockLoading: true
		printErrors: false
		JsonAdapter { id: saved; property var searches: [] }
	}
}
