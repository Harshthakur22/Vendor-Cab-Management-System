package com.vendor.config;

import com.vendor.service.DocumentService;
import lombok.RequiredArgsConstructor;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
@RequiredArgsConstructor
public class ScheduledTasks {
    
    private static final Logger logger = LoggerFactory.getLogger(ScheduledTasks.class);
    private final DocumentService documentService;
    
    /**
     * Runs daily at 2 AM to mark expired documents
     */
    @Scheduled(cron = "0 0 2 * * ?")
    public void markExpiredDocuments() {
        logger.info("Starting scheduled task to mark expired documents");
        try {
            documentService.markExpiredDocuments();
            logger.info("Successfully marked expired documents");
        } catch (Exception e) {
            logger.error("Error marking expired documents", e);
        }
    }
}

