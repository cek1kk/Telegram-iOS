import Foundation
import Postbox

public class LocallyDeletedMessageAttribute: MessageAttribute {
    public let date: Int32

    public init(date: Int32) {
        self.date = date
    }

    required public init(decoder: PostboxDecoder) {
        self.date = decoder.decodeInt32ForKey("d", orElse: 0)
    }

    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(self.date, forKey: "d")
    }
}

public extension Message {
    var isLocallyDeleted: Bool {
        for attribute in self.attributes {
            if attribute is LocallyDeletedMessageAttribute {
                return true
            }
        }
        return false
    }
}

func markMessagesAsLocallyDeleted(transaction: Transaction, ids: [MessageId], channelPts: Int32? = nil) {
    let deletedDate = Int32(Date().timeIntervalSince1970)
    for id in ids {
        transaction.updateMessage(id, update: { currentMessage in
            let alreadyDeleted = currentMessage.isLocallyDeleted
            if alreadyDeleted && channelPts == nil {
                return .skip
            }
            var attributes = currentMessage.attributes
            if !alreadyDeleted {
                attributes.append(LocallyDeletedMessageAttribute(date: deletedDate))
            }
            if let channelPts {
                for i in (0 ..< attributes.count).reversed() {
                    if attributes[i] is ChannelMessageStateVersionAttribute {
                        attributes.remove(at: i)
                    }
                }
                attributes.append(ChannelMessageStateVersionAttribute(pts: channelPts))
            }
            var storeForwardInfo: StoreMessageForwardInfo?
            if let forwardInfo = currentMessage.forwardInfo {
                storeForwardInfo = StoreMessageForwardInfo(
                    authorId: forwardInfo.author?.id,
                    sourceId: forwardInfo.source?.id,
                    sourceMessageId: forwardInfo.sourceMessageId,
                    date: forwardInfo.date,
                    authorSignature: forwardInfo.authorSignature,
                    psaType: forwardInfo.psaType,
                    flags: forwardInfo.flags
                )
            }
            return .update(StoreMessage(
                id: currentMessage.id,
                customStableId: nil,
                globallyUniqueId: currentMessage.globallyUniqueId,
                groupingKey: currentMessage.groupingKey,
                threadId: currentMessage.threadId,
                timestamp: currentMessage.timestamp,
                flags: StoreMessageFlags(currentMessage.flags),
                tags: currentMessage.tags,
                globalTags: currentMessage.globalTags,
                localTags: currentMessage.localTags,
                forwardInfo: storeForwardInfo,
                authorId: currentMessage.author?.id,
                text: currentMessage.text,
                attributes: attributes,
                media: currentMessage.media
            ))
        })
    }
}
